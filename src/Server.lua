-- Server simulation, validated intent, and durable profile boundaries.
-- The builder lexically provides Config/Feel/Mining/Rules/Profile/Cards/Persistence/World.
local Players=game:GetService('Players')
local RS=game:GetService('ReplicatedStorage')
local RunService=game:GetService('RunService')
local Http=game:GetService('HttpService')
local Debris=game:GetService('Debris')
-- Soft shutdown, the holding side (release audit, Dec 1: "an update kicks everyone").
-- When the game is updated, BindToClose (at the end of this script) sends everyone to
-- one reserved server instead of kicking them. That server is this script too: it loads
-- no profile (the old server is still saving and unlocking them) and sends everyone back
-- to a public server of the new version after a short wait. The game reserves servers for
-- nothing else, and a player's paid private server has an owner, so this test is enough.
do
 if game.PrivateServerId~='' and game.PrivateServerOwnerId==0 and not RunService:IsStudio() then
  local Teleport=game:GetService('TeleportService')
  local function back(pl)
   task.wait(4) -- (lets the old server finish saving before the new one asks for the save)
   for attempt=1,5 do
    if pl.Parent~=Players then return end
    if pcall(Teleport.TeleportAsync,Teleport,game.PlaceId,{pl}) then return end
    task.wait(2*attempt)
   end
  end
  Players.PlayerAdded:Connect(function(pl) task.spawn(back,pl) end)
  for _,pl in ipairs(Players:GetPlayers()) do task.spawn(back,pl) end
  return
 end
end
local RoleConfig: any,RoleEffects: any,DiscoveryService: any=DroneConfig,DroneRoleEffects,MiningDiscoveries
local C: any,R: any=Config,Rules
local Pro: any,Ca: any=Profile,Cards
-- Effect packs and showroom pieces stay in Workspace so they can be browsed in Edit, but
-- none of them belong in a game (owner, Nov 25: "hiding all the effect packs in workspace
-- as soon as you start"). Before anyone joins, every top-level Workspace child that is not
-- part of the game moves to ServerStorage.EditShowroom, its scripts disabled first, so it is
-- never replicated, drawn or run. Give a new top-level item the attribute KeepInPlay=true to
-- keep it in the world.
do
 local KEEP={MiningAway=true,Terrain=true,Camera=true,SpawnLocation=true,Converter=true,Crystal=true,
  Drone=true,construct=true,Baseplate=true,PlayerDrones=true,Patches=true,DroneRoleClientEffects=true,DroneRoleState=true}
 local shelf=Instance.new('Folder');shelf.Name='EditShowroom'
 local moved={}
 for _,child in ipairs(workspace:GetChildren()) do
  if not KEEP[child.Name] and child:GetAttribute('KeepInPlay')~=true and not Players:GetPlayerFromCharacter(child)
   and (child:IsA('Model') or child:IsA('Folder') or child:IsA('BasePart') or child:IsA('BaseScript')) then
   for _,d in ipairs(child:GetDescendants()) do if d:IsA('BaseScript') then d.Enabled=false end end
   if child:IsA('BaseScript') then child.Enabled=false end
   child.Parent=shelf;table.insert(moved,child.Name)
  end
 end
 shelf:SetAttribute('Moved',table.concat(moved,', '))
 shelf.Parent=game:GetService('ServerStorage')
end
-- Drone bodies modelled in Blender (owner, Nov 27: "make them the game drones";
-- owner, Nov 29: "export and upload them all to roblox": tools/blender_drone_*.py,
-- exported by tools/blender_drone_export.py, assets/drones/export/*.fbx).
-- Loaded once here and shared in ReplicatedStorage.DroneMeshes as plain anchored
-- MeshParts, one Model per drone whose pivot is the drone's origin from Blender.
-- Each piece arrives as '<Piece>__<Colour>': it is painted that colour and
-- named after the piece. A drone made of parts that move on their own (the
-- twin, owner: "export the new two part drone as two parts as they need to
-- be animated individually") keeps each as its own Model (Twin_Top,
-- Twin_Bottom) pivoted at that part's origin (PIVOTS, from Blender). The FBX
-- import arrives 100 times too big, so it is scaled here. A child 'Done' marks the end; a drone whose model failed keeps
-- its old look.
do
 local folder=Instance.new('Folder');folder.Name='DroneMeshes';folder.Parent=RS
 local COLOURS={White=Color3.fromRGB(238,238,236),Black=Color3.fromRGB(14,14,16),Dark=Color3.fromRGB(36,37,41),
  MidGrey=Color3.fromRGB(92,94,98),LightGrey=Color3.fromRGB(184,184,180)}
 local PIVOTS={Twin_Top=Vector3.new(0,.812,0),Twin_Bottom=Vector3.new(0,-.812,0)}
 task.spawn(function()
  local insert=game:GetService('InsertService')
  for _,entry in ipairs({{'Laser',128537400293173},{'Puller',122603487299706},{'Vacuum',137681358801534},{'Twin',101535229792307},{'Plated',74784466815685},
   {'Split',80130773712374},{'Cradle',105021216543938},{'Shard',104954298225827},{'Visor',104443807133272}}) do -- (Dec 6: the other four are the stronger shells, Items.SHELL) -- (Plated: one of the Dec 4 geometric drones, assets/drones/geo_ids.json; the charger's shell since Dec 5)
   local ok,asset=pcall(insert.LoadAsset,insert,entry[2])
   local root=ok and asset and asset:FindFirstChildWhichIsA('Model')
   if root then
    root:ScaleTo(root:GetScale()*.01)
    local m=Instance.new('Model');m.Name=entry[1]
    local pivot=root:GetPivot()
    local groups={}
    for _,p in ipairs(root:GetDescendants()) do
     if p:IsA('MeshPart') then
      p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Massless=true;p.CastShadow=true
      p.Material=Enum.Material.SmoothPlastic
      local piece,colour=p.Name:match('^(.-)__(%w+)$')
      p.Name=piece or p.Name
      p.Color=COLOURS[colour or 'White'] or COLOURS.White
      local group=p.Parent and p.Parent.Name:gsub('_Export$','')
      if group and PIVOTS[group] then
       if not groups[group] then
        local g=Instance.new('Model');g.Name=group;g.WorldPivot=pivot*CFrame.new(PIVOTS[group]);g.Parent=m
        groups[group]=g
       end
       p.Parent=groups[group]
      else
       p.Parent=m
      end
     end
    end
    m.WorldPivot=pivot
    asset:Destroy()
    m.Parent=folder
   else
    warn('DroneMeshes: could not load '..entry[1]..' ('..tostring(entry[2])..'): '..tostring(asset))
   end
  end
  local done=Instance.new('BoolValue');done.Name='Done';done.Value=true;done.Parent=folder
 end)
end
-- An opt-in showroom cast. Nearby players share one clock and a single visual pass.
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, player)
 if prompt.Name ~= "CastWindV1" then return end
 local root = workspace:FindFirstChild("VERSION 1")
 if not root or root:GetAttribute("WindVortexVersion") ~= 1 then return end
 local switch = root:FindFirstChild("Replay")
 if not switch or prompt.Parent ~= switch or not prompt.Enabled then return end
 local character = player.Character
 local body = character and character:FindFirstChild("HumanoidRootPart")
 if not body or (body.Position-switch.Position).Magnitude > prompt.MaxActivationDistance+2 then return end
 local now = workspace:GetServerTimeNow()
 local previous = root:GetAttribute("CastAt")
 if previous and now-previous < 4.6 then return end
 root:SetAttribute("CastAt", now + .10)
end)
local scene: any=World.initialize()
World.placeStart(scene)
World.applyQuarryTextures(scene)
local root,home=scene.root,scene.home
-- The sky station (Dec 3): the depot's home (MiningAway DepotHome, a ground
-- point) is up on the deck now.
if Config.DigCube.HUB_GROUND_R<=0 and home.Y<Config.DigCube.STATION.y-50 then
 home=Vector3.new(home.X,Config.DigCube.STATION.y+.5,home.Z);scene.home=home
end
root:SetAttribute('FieldToolsEnabled',scene.runStart==nil)
if scene.flatFields then root:SetAttribute('WholeFields',true) end
if scene.runStart then root:SetAttribute('StarterLookAt',scene.runStart) end
if scene.runStart then
 root:SetAttribute('PackCounterPosition',scene.packStation.Position)
 local depot=scene.map:FindFirstChild('SimpleFlatTestMap')
 local floor=depot and depot:FindFirstChild('HubPad')
 if floor and floor:IsA('BasePart') then
  scene.depotFloor=floor
  root:SetAttribute('DepotFloorFrame',floor.CFrame);root:SetAttribute('DepotFloorSize',floor.Size)
 end
end
local function folder(parent,name)
 local f=Instance.new('Folder');f.Name=name;f.Parent=parent;return f
end
local droneFolder=root:FindFirstChild('Drones') or folder(root,'Drones')
local net=folder(RS,'MiningAway')
local command=Instance.new('RemoteEvent');command.Name='Command';command.Parent=net
do local event=Instance.new('RemoteEvent');event.Name='Sale';event.Parent=net end
-- Runtime entity graphs are mutually recursive. Keep their dynamic Roblox
-- boundaries explicit rather than expanding an unbounded inferred table type.
local profiles: {[number]: any}={}
local drones: {[string]: any}={}
local swarmGrid: any=nil
local patches: {any}={}
scene.patchById=scene.flatFields and {} or patches
scene.squareFields={}
scene.cubeCruiseHeight=20
-- The floor a following drone cruises over. (Owner, Dec 4: "bug: mining drones
-- just continue to fly up". Since the hub went up to the sky station, `home` is
-- on its deck, 700 studs up, and the follow height was still measured from it:
-- a drone with nothing to cut climbed for the station from the ground. Now it
-- is the deck while you are up there and the ground while you are down.)
function scene.cruiseFloor(y)
 local D=Config.DigCube
 if D.HUB_GROUND_R<=0 and not D.inSky(y) then return D.GROUND end
 return home.Y
end
local resources: {[string]: any}={}
local logistics: any=nil
local consumableService: any=nil
scene.loading={}
-- At most one replacement Player may wait per user. A reconnect cannot acquire
-- another lease until the retiring local session is saved and released.
scene.pendingJoins={}
local now=workspace:GetServerTimeNow()
local elapsed,snapshotElapsed,autosaveElapsed=0,0,0
local seed=Random.new()
local instanceId=(game.JobId~='' and game.JobId or Http:GenerateGUID(false))
local inStudio=RunService:IsStudio()
local preview=inStudio or game.GameId==0
-- Runtime-only test perks: never add cards, upgrades or fleet ownership to a save.
local testPerks={scope='Fleet',effects={plotAuto=1,capacity=C.Capacity/Ca.BASE_CAPACITY-1}}
local function previewPerks(p) return p and p.testFleet and testPerks or nil end
local adapter
if preview then adapter=Persistence.previewAdapter('MiningAwayPreview:'..instanceId)
else adapter=Persistence.dataStore(game:GetService('DataStoreService'):GetDataStore('MiningAwayProfiles_v2')) end
local store=Persistence.new(adapter,{
 owner=instanceId,now=os.time,wait=task.wait,leaseSeconds=180,maxAttempts=3,
 newProfile=function(uid)
  local profile=Pro.new(uid,seed:NextInteger(1,2147483000),scene.runStart and RoleConfig or nil,scene.flatFields)
  -- (Release playtest, Dec 9: a new bag starts empty. The old run's six
  -- starter pieces, Workshop.starterCargo, showed as 6/100 before the intro
  -- said to mine.)
  return profile
 end,
 migrate=function(data,uid) return Pro.migrate(data,uid) end,validate=Pro.validate,
})
root:SetAttribute('PersistenceMode',preview and 'PREVIEW • isolated temporary profiles' or 'DataStore • session-locked')
root:SetAttribute('Build','main')
local function data(p: any): any return p.session.data end
local function healthy(p: any) return p and not p.leaving and not p.busy and store:healthy(p.session) end
local function notice(p,message)
 if p.player.Parent then p.player:SetAttribute('MA_Notice',message) end
end
-- Orders (Shops.Orders: the Foreman's line and the daily orders). Things
-- that happen in the game count toward them here; scene.zoneStep rolls the
-- day, keeps the levels (drones, depth) and publishes MA_Orders.
function scene.orderTick(p,kind,amount,ctx)
 if not p or p.leaving or not p.session or not p.session.data then return end
 if Shops.Orders.tick(p.session.data,kind,amount,ctx) then p.dirty=true;p.ordersDirty=true end
 -- (The rock folk's quests count the same things: Shops.RockFolk.)
 if Shops.RockFolk.tick(p.session.data,kind,amount,ctx) then p.dirty=true;p.rocksDirty=true end
end
-- The name of the ground at world x, z (DigCube.BIOMES: Meadow, Amber,
-- Ruby, Quartz, Violet, Diamond, ...), for the rock folk's ground tasks.
function scene.groundName(x,z)
 local D=Config.DigCube
 if not D.GROUND_GRADIENT or not D.BIOME_SEEDS then return nil end
 local kind=D.BIOMES[D.biomeAt(x,z)[3]]
 return kind and kind.name or nil
end
function scene.orderClaim(p,payload)
 if type(payload)~='table' or type(payload.key)~='string' or #payload.key>8 or p.leaving or p.busy then return end
 local profile=p.session.data
 -- (The daily orders wait for their rung: scene.OPENS.)
 if payload.key~='story' and not scene.opened(p,'daily') then return end
 local reward,title=Shops.Orders.claim(profile,payload.key)
 if not reward then return end
 local run=profile.run
 local cash=math.max(0,math.floor(reward.cash or 0))
 run.wallet.Quartz=math.min(2^50,run.wallet.Quartz+cash);run.credits=run.wallet.Quartz
 if reward.item and scene.itemGive then for _=1,reward.count or 1 do scene.itemGive(p,reward.item,'order') end end
 p.dirty=true;p.publishDirty=true;p.ordersDirty=true
 scene.orderSerial=(scene.orderSerial or 0)+1
 p.player:SetAttribute('MA_OrderDone',tostring(title)..'|'..cash..'|'..scene.orderSerial)
 notice(p,tostring(title)..' done · +$'..cash)
end
local function publish(p)
 if not p.player.Parent then return end
 if scene.leaderstats then scene.leaderstats(p) end
 p.player:SetAttribute('MA_Artifacts',data(p).artifacts or 0)
 p.player:SetAttribute('MA_ModsSeen',data(p).modsSeen or 0)
 local copy={}
 for key,value in pairs(data(p)) do if key~='seed' and key~='receipts' then copy[key]=Pro.clone(value) end end
 copy.capacity=Ca.capacity(copy,previewPerks(p));copy.cargoUnits=Pro.cargoUnits(copy);copy.nextPackPrice=Ca.price(copy);copy.packSpeed=Shops.packSpeed(copy);copy.packCurrency=Shops.PACK_CURRENCY;copy.prestigePreview=Pro.prestigePreview(data(p))
 copy.workshop=Ca.workshopRows(copy)
 -- (The intro: a new start buys every shell; the bay counts like the server.)
 copy.introNoFree=scene.introNoFree(p)
 -- Gear the client draws with (the vacuum cone and the gem rope reach).
 p.player:SetAttribute('MA_VacReach',Shops.gearValue(copy,'reach'))
 p.player:SetAttribute('MA_VacCone',Shops.gearValue(copy,'mouth'))
 -- (How much longer your vacuum streak holds, Shops 'hold': DigVacuum.)
 p.player:SetAttribute('MA_VacHold',Shops.gearValue(copy,'hold'))
 p.player:SetAttribute('MA_RopeReach',Shops.gearValue(copy,'rope'))
 -- (The research station opens with your first formula: TutorialView.)
 p.player:SetAttribute('MA_LabOpen',Shops.Items.labOpen(copy))
 -- (The zones' teleport pads you bought, in zone order: SkyStation.padGlow darkens the rest.)
 p.player:SetAttribute('MA_Pads',Shops.padsOpen(copy))
 local magnetBonus=Ca.magnetBonus(copy)*Workshop.ORE_REACH_SCALE
 p.magnetRange=OreDrops.MAGNET_RANGE+magnetBonus;p.cargoReach=OreDrops.CARGO_REACH+magnetBonus
 p.fieldCharge=Workshop.effect(copy,'fieldCharge')
 p.pressDuration=Workshop.pressDuration(copy)
 p.shiftSeconds=Workshop.effect(copy,'shiftRelay')
 p.vacuumReach=Workshop.starLevel(copy,'vacuum')>0 and 76 or 64
 copy.storageCapacity=Logistics.CAPACITY
 if logistics and logistics.view then copy.logisticsStates=logistics:view(p) end
 copy.deliveryUnits=0;copy.deliveryQuartz=scene.runStart and Pro.deliveryQuartz(copy) or 0
 for _,manifest in pairs(copy.run.deliveries) do
  for _,units in pairs(manifest.cargo) do copy.deliveryUnits+=units end
 end
 -- The active preview crew is presentation data, never permanent ownership.
 if scene.runStart or p.testFleet or Workshop.starLevel(copy,'vacuum')>0 or Workshop.starLevel(copy,'cultivator')>0 then
  copy.activeFleet=Pro.clone(scene.runtimeFleet(p))
 end
 copy.testCrewActive=p.testFleet~=nil
 copy.droneStats={};copy.droneRoles={};for _,d in ipairs(p.drones) do copy.droneStats[d.id]=d.stats;copy.droneRoles[d.id]=d.role end
 local autoMine,autoHaul=scene.runStart~=nil,Workshop.starLevel(copy,'autosell')>0
 for _,d in ipairs(p.drones) do
  autoMine=autoMine or (DroneRoles.isWorker(d.role) and (d.stats.plotAuto or 0)>0);autoHaul=autoHaul or d.role=='Courier'
 end
 p.player:SetAttribute('MA_RubbleUnits',p.rubbleUnits or 0);p.player:SetAttribute('BackpackUnits',copy.cargoUnits);p.player:SetAttribute('BackpackCapacity',copy.capacity)
 p.player:SetAttribute('StorageUnits',Logistics.bagUnits(copy.run.logistics.storage))
 p.player:SetAttribute('StorageCapacity',Logistics.CAPACITY)
 p.player:SetAttribute('LaunchCargoUnits',Logistics.bagUnits(copy.run.logistics.launchCargo))
 p.player:SetAttribute('AutomationMineEnabled',autoMine);p.player:SetAttribute('AutomationHaulEnabled',autoHaul)
 p.player:SetAttribute('QueuedOreCount',#(p.oreQueue or {}))
 p.player:SetAttribute('QueuedOreIds',Http:JSONEncode(p.oreQueue or {}))
 copy.seed=nil;copy.receipts=nil
 if p.recentSales then
  for _,receipt in ipairs(p.recentSales) do
   if receipt.runId==copy.run.id and now-receipt.at<12 then
    copy.recentSales=copy.recentSales or {}
    table.insert(copy.recentSales,receipt)
   end
  end
 end
 if scene.runStart then copy.consumables=nil end
 if copy.run.pendingOffer then
  copy.run.pendingOffer.seed=nil
  if copy.run.pendingOffer.opened==false then copy.run.pendingOffer.choices=nil end
 end
 copy.saveMode=preview and 'Preview — temporary profiles' or 'Saved profile';copy.pendingTransaction=p.busy or p.session.readOnly or false
 p.player:SetAttribute('MA_Profile',Http:JSONEncode(copy))
 if scene.fieldTools then scene.fieldTools:refreshStock(p) end
 p.player:SetAttribute('MA_SaveStatus',p.session.lost and 'Session lost — progress paused' or (p.session.readOnly and 'Save uncertain — reconciling' or (preview and 'PREVIEW • not saved across restarts' or 'Saved • autosave active')))
end
function scene.applyWalkSpeed(p) -- (+ the boots you bought, Shops.BOOTS)
 local humanoid=p.player.Character and p.player.Character:FindFirstChildOfClass('Humanoid')
 if humanoid then humanoid.WalkSpeed=16+2*Workshop.starLevel(data(p),'walk')+Shops.bootSpeed(data(p)) end
end
local function characterRoot(p: any): any
 local ch=p.player.Character;local h=ch and ch:FindFirstChildOfClass('Humanoid');local hr=ch and ch:FindFirstChild('HumanoidRootPart')
 return h and h.Health>0 and hr or nil
end
local function atStation(p,station,radius)
 local hr=characterRoot(p);return hr and station and (hr.Position-station.Position).Magnitude<(radius or 18)
end
local function atHome(p)
 local hr=characterRoot(p);return hr and ((hr.Position-home).Magnitude<30 or (scene.printer and (hr.Position-scene.printer.Position).Magnitude<16))
end
-- Orders belong to a field footprint with a forgiving walking margin.
local function nearMiningField(position,field)
 local localPoint=field.part.CFrame:PointToObjectSpace(position)
 return math.abs(localPoint.X)<=field.part.Size.X*.5+18 and math.abs(localPoint.Z)<=field.part.Size.Z*.5+18 and math.abs(localPoint.Y)<=45
end
local function updateSlots(r)
 local count=0;for _ in pairs(r.slots) do count=count+1 end
 if r.part and r.part.Parent then
  r.part:SetAttribute('SlotsUsed',count)
  r.part:SetAttribute('SlotCapacity',math.max(r.limit or 1,count))
 end
end
local function sameRockType(d,r,allowCrewAssist: boolean?)
 -- Shared pin assignments and Aftershock may span roles within one crew.
 local role=DroneRoles.canonical(d.role)
 if r.clusterShot and r.clusterShot.drone~=d then return false end
 if role=='Nomad' and r.kind=='Geode' and not r.field.cfg.ContinuousCrystals then return false end
 for id in pairs(r.slots) do
  local worker=drones[id]
  if not worker or worker.owner~=d.owner or (not allowCrewAssist and DroneRoles.canonical(worker.role)~=role) then return false end
 end
 -- Autonomous orbital/scrap drones also occupy their real current job.
 -- Player-placed consumables have no actor reservation and remain tools.
 for _,p in pairs(profiles) do
  local ability=p.ability
  if ability and ability.runId==data(p).run.id then
   local function conflicts(id,target)
    local worker=id and drones[id]
    return target==r.id and worker and worker.hp>0 and (worker.owner~=d.owner or (not allowCrewAssist and DroneRoles.canonical(worker.role)~=role))
   end
   if ability.charge and now<=ability.charge.expires and conflicts(ability.charge.actorId,ability.charge.targetId) then return false end
   if ability.burn and ability.burn.remaining>0 and conflicts(ability.burn.actorId,ability.burn.targetId) then return false end
   if ability.swarm and now<ability.swarm.expires then
    for _,bot in ipairs(ability.swarm.bots) do if conflicts(ability.swarm.actorId,bot.targetId) then return false end end
   end
  end
 end
 return true
end
local function release(d: any,keepCombatEffects: boolean?,keepBreakContact: boolean?): ()
 if d.specialJob and d.specialJob.projectile and not d.specialJob.impacted then d.specialJob.projectile:Destroy() end
 if d.specialJob and d.target and not d.target.paid and d.target.part:GetAttribute('EffectDrone')==d.id then
  d.target.part:SetAttribute('EffectCancelledSerial',d.specialJob.serial);d.target.part:SetAttribute('EffectType',nil)
 end
 if d.specialRecovery and d.specialRecovery.part.Parent and d.specialRecovery.part:GetAttribute('EffectDrone')==d.id then
  local part=d.specialRecovery.part
  part:SetAttribute('EffectPausedAt',0);part:SetAttribute('EffectCancelledSerial',d.specialRecovery.serial)
 end
 d.specialJob=nil;d.nextNeedleAt=nil;d.specialRecovery=nil;d.specialPausedAt=nil;d.obstructedAt=nil;d.manualTarget=nil
 d.specialClear=nil;d.specialQueryAt=nil
 d.resumeResourceId=nil;d.resumePin=nil;d.chargedPin=nil;d.squareHelpAt=nil
 d.chargeSite=nil
 if d.target then local r=d.target;r.slots[d.id]=nil;updateSlots(r) end
 d.target=nil;d.squareJob=nil;d.mining=false;d.beamSince=0;d.warmAt=nil;d.mineCharge=0;d.forkUntil=0;d.forkTargetId=nil;d.combatTarget=nil;d.targetPosition=nil
 d.breaker=nil;d.growPlan=nil;d.growAt=nil;d.workStation=nil;d.workSeat=nil;d.workTargetId=nil;d.workYaw=nil
 d.lingerUntil=nil;d.lingerGoal=nil
 if not keepBreakContact then d.mineBreakContact=nil end
 if not keepCombatEffects then d.chainUntil=0;d.chainTargetId=nil end
 if not keepCombatEffects then d.chargeAt=nil;d.chargeTarget=nil end
end
local function retireTarget(d,keepBreakContact)
 local finished=d.target and d.target.paid and DroneRoles.isWorker(d.role)
 local station=finished and ((d.breaker and d.breaker.station) or d.goal or d.pos)
 local impact=d.breaker
 if impact and impact.phase=='Impact' then
  -- A teammate retired the stone during its weight hold. Lift safely without
  -- applying the delayed hit to a replacement target.
  impact.phase='Recover';impact.phaseAt=now
 elseif impact and impact.phase~='Recover' then impact=nil end
 release(d,false,keepBreakContact);d.breaker=impact
 if finished then
  local p=profiles[d.owner];local hasNext=d.autoField~=nil or (p and (p.miningSquare~=nil or #(p.oreQueue or {})>0))
  d.lingerUntil=now+(hasNext and .2 or 1);d.lingerGoal=station
 end
end
local function spend(d)
 for _,p in ipairs(patches) do R.spend(p.e,d.id) end
end
local function dropFieldIfEmpty(p: any,fieldId: any)
 if not fieldId then return end
 for _,d in ipairs(p.drones) do if d.hp>0 and d.field==fieldId then return end end
 local field=scene.patchById[fieldId]
 if field then
  R.removeUser(field.e,p.player.UserId,data(p).run.id)
 end
end
local function leaveDroneField(p: any,d: any)
 local old=d.field
 release(d);spend(d);d.field=nil;d.autoField=nil;d.commandOutAt=nil
 if d.hp>0 then d.state='Return' end
 dropFieldIfEmpty(p,old)
end
local function leaveField(p: any,keepField: number?,keepBreakContact: boolean?,keepCarriers: boolean?): ()
 p.oreQueue={};p.workField=nil
 scene.clearSquare(p)
 if consumableService then consumableService:clear(p) end
 if p.ability then DroneAbilities.cancel(p.ability);RoleEffects.ClearAbility(p.player.UserId) end
 local runId=data(p).run.id
 for _,field in ipairs(patches) do
  if field.id~=keepField then
   R.removeUser(field.e,p.player.UserId,runId)
  end
 end
 for _,d in ipairs(p.drones) do if not keepCarriers or not d.carrierId then release(d,false,keepBreakContact);spend(d);d.field=nil;d.autoField=nil;d.state=d.hp>0 and 'Return' or d.state end end
end
function scene.markRecall(d)
 d.recallSerial=(d.recallSerial or 0)+1;d.recallAt=now
 d.model:SetAttribute('RecallSerial',d.recallSerial);d.model:SetAttribute('RecallAt',now)
end
function scene.recallCue(p,keepCarriers)
 p.recallSerial=(p.recallSerial or 0)+1
 p.player:SetAttribute('MA_RecallSerial',p.recallSerial);p.player:SetAttribute('MA_RecallAt',now)
 for _,d in ipairs(p.drones) do
  if d.hp>0 and (not keepCarriers or not d.carrierId) then
   d.state='Follow';scene.markRecall(d)
  end
 end
end
local function recallFromField(p)
 if not healthy(p) then return end
 local hr=characterRoot(p);if not hr then return end
 local square=p.miningSquare
 if square then
  local delta=hr.Position-square.center
  if delta.X*delta.X+delta.Z*delta.Z<=Mining.SELECTOR_LEASH^2 and math.abs(delta.Y)<=32 then return end
  -- Depot visits leave the crew working, including the shops beyond the Pack Counter.
  local floor=scene.depotFloor
  if scene.runStart and square.field.cfg.SelectionOnly and scene.packStation
   and Mining.onSelectorDepotRoute(hr.Position,square.center,scene.packStation.Position,floor and floor.CFrame,floor and floor.Size) then return end
 end
 local hasOrders=p.workField~=nil or #(p.oreQueue or {})>0
 local field=p.workField and scene.patchById[p.workField]
 if not field then
  for _,d in ipairs(p.drones) do if not d.carrierId and d.field and scene.patchById[d.field] then field=scene.patchById[d.field];hasOrders=true;break end end
 end
 if not square and (not hasOrders or not field or nearMiningField(hr.Position,field)) then return end
 leaveField(p,nil,nil,true)
 if square then notice(p,'Too far from the pin. Crew following you.') end
 scene.recallCue(p,true)
 p.publishDirty=true
end
local colors={Blue=Color3.fromRGB(86,190,255),Red=Color3.fromRGB(255,110,118),Green=Color3.fromRGB(116,230,157)}
local TEST_ROLES={}
for _,name in ipairs(RoleConfig.TypeOrder) do
 local role=RoleConfig.StudioRoles[name];colors[name]=RoleConfig.Types[name].Color
 table.insert(TEST_ROLES,{type=name,name=name,height=role.height,base=role.base})
end
function scene.runtimeFleet(p: any)
 local profile=data(p)
 local base=p.testFleet or profile.fleet
 -- (A miner whose mining shell is off, in the drone bay, is parked: Items.)
 local bare=type(profile.items)=='table' and type(profile.items.bare)=='table' and profile.items.bare
 if bare and not p.testFleet then
  local kept={}
  for _,owned in ipairs(base) do if not bare[owned.id] then table.insert(kept,owned) end end
  base=kept
 end
 local fleet=table.clone(base)
 -- A new start (Profile newStart) flies only the starter miners bought at
 -- the Gear Shop (Shops.GEAR 'miner'); prestige and bought drones always fly.
 if not p.testFleet and scene.tutorialActive(p) then
  local out=Shops.gearLevel(profile,'miner');fleet={}
  for i,owned in ipairs(base) do if i>(profile.starterDrones or 0) or i<=out then table.insert(fleet,owned) end end
 end
 if scene.runStart then
  local role=RoleConfig.StudioRoles.Courier
  for slot=1,(scene.flatFields and 0 or Workshop.EMPTIERS) do
   table.insert(fleet,{id=Workshop.emptierId(profile.run.id,slot),type='Courier',role='Courier',name='Emptier '..slot,flightHeight=role.height,base=role.base})
  end
  local hasPress=false
  for _,owned in ipairs(base) do if owned.role=='Compactor' then hasPress=true;break end end
  if not hasPress and Workshop.effect(profile,'compactor')>0 then
   role=RoleConfig.StudioRoles.Compactor
   table.insert(fleet,{id=profile.run.id..':compactor',type='Compactor',role='Compactor',name='Compactor',flightHeight=role.height,base=role.base})
  end
 end
 for _,entry in ipairs(Workshop.STAR_CATALOG) do
  if not entry.role or Workshop.starLevel(profile,entry.id)==0 then continue end
  local present=false
  for _,owned in ipairs(base) do if owned.role==entry.role then present=true;break end end
  if not present then
   local role=RoleConfig.StudioRoles[entry.role]
   table.insert(fleet,{id=profile.run.id..':'..entry.id,type=entry.role,role=entry.role,name=RoleConfig.Types[entry.role].DisplayName,
    flightHeight=role.height,base=role.base})
  end
 end
 return fleet
end
local function includePurchasedSpecials(p: any,fleet: any)
 local present={};for _,owned in ipairs(fleet) do present[owned.id]=true end
 for _,owned in ipairs(data(p).fleet) do
  if DroneCatalog.Types[owned.role] and not present[owned.id] then table.insert(fleet,Pro.clone(owned));present[owned.id]=true end
 end
 return fleet
end
local function roleTestFleet(p: any,starterOnly: boolean?,digCrew: any)
 p.testRoll=(p.testRoll or 0)+1
 local fleet,counts={},{}
 local names={Striker='Miner',Courier='Emptier',Medic='Healer',Dart='Grower',Charger='Breaker',Orbiter='Orbital',Scrapper='Swarm'}
 local order={'Striker','Courier','Courier','Medic','Dart','Charger','Orbiter','Scrapper'}
 local optional={Starforge=true,Frostbite=true,Resonator=true,Ramiel=true,Nomad=true}
 if digCrew then
  -- A small random crew for the Dig Cube (owner, Nov 22: all 14 at once was
  -- far too confusing): the real first miner plus 3 different dig roles.
  -- Only the active types for now (owner: 6 drones or less, DroneCatalog.ACTIVE).
  local pool={'Lancer','Charger','Ballcaster','Needler','Frostbite','Ramiel','Gridcutter','Starforge','Resonator'}
  order={'Striker'}
  if type(digCrew)=='table' then for _,name in ipairs(digCrew) do if name~='Striker' then table.insert(order,name) end end
  else for _=1,3 do table.insert(order,table.remove(pool,math.random(1,#pool))) end end
 else
  for _,name in ipairs(DroneCatalog.Order) do if name~='Laser' and (not starterOnly or not optional[name]) then table.insert(order,name) end end
  if (scene.runStart or scene.flatFields) and not starterOnly then table.insert(order,'Needler');table.insert(order,'Ballcaster') end
 end
 for i,name in ipairs(order) do
  counts[name]=(counts[name] or 0)+1
  local role=RoleConfig.StudioRoles[name]
  local owned
  if DroneCatalog.Types[name] then for _,candidate in ipairs(data(p).fleet) do if candidate.role==name then owned=Pro.clone(candidate);break end end end
  table.insert(fleet,owned or {id=string.format('test:%d:%d:%d',p.player.UserId,p.testRoll,i),type=name,role=name,name=(names[name] or RoleConfig.Types[name].DisplayName)..(name=='Courier' and ' '..counts[name] or ''),flightHeight=role.height,base=Pro.clone(role.base)})
 end
 -- Keep the real first miner's identity so named cards also work in this test.
 local miner=Pro.clone(data(p).fleet[1]);miner.role='Striker';miner.name='Miner';fleet[1]=miner
 if digCrew then
  local shown={}
  for _,d in ipairs(fleet) do table.insert(shown,d.name or d.role) end
  p.digCrewNames=table.concat(shown,', ')
  p.player:SetAttribute('MA_TestLoadoutLabel','Dig crew: '..p.digCrewNames)
  return fleet
 end
 if not starterOnly then
  local ink=Pro.clone(miner);ink.id=string.format('test:%d:%d:%d',p.player.UserId,p.testRoll,#fleet+1)
  ink.name='Inkbeam';ink.type='Blue';ink.beamVariant='Inkbeam';table.insert(fleet,ink)
 end
 p.player:SetAttribute('MA_TestLoadoutLabel',(starterOnly and 'Core crew' or 'All drone types')..' · Rock Scanner · max backpack')
 return includePurchasedSpecials(p,fleet)
end
local function randomTestFleet(p: any)
 p.testRoll=(p.testRoll or 0)+1
 local picks={TEST_ROLES[2]} -- Every preview loadout can mine; support is random.
 for _=2,seed:NextInteger(RoleConfig.Settings.TestSquadMin,RoleConfig.Settings.TestSquadMax) do
  local weight=0;for _,role in ipairs(TEST_ROLES) do weight+=RoleConfig.Types[role.type].Weight end
  local pick=seed:NextNumber(0,weight)
  for _,role in ipairs(TEST_ROLES) do pick-=RoleConfig.Types[role.type].Weight;if pick<=0 then table.insert(picks,role);break end end
 end
 for i=#picks,2,-1 do local j=seed:NextInteger(1,i);picks[i],picks[j]=picks[j],picks[i] end
 local fleet,counts={},{};for _,role in ipairs(TEST_ROLES) do counts[role.type]=0 end
 for i,role in ipairs(picks) do
  counts[role.type]+=1
  table.insert(fleet,{id=string.format('test:%d:%d:%d',p.player.UserId,p.testRoll,i),type=role.type,role=role.type,name=role.name..' '..counts[role.type],flightHeight=role.height,base=Pro.clone(role.base)})
 end
 local labels={};for _,role in ipairs(TEST_ROLES) do if counts[role.type]>0 then table.insert(labels,role.name..' '..counts[role.type]) end end
 p.player:SetAttribute('MA_TestLoadoutLabel',table.concat(labels,' · '))
 return includePurchasedSpecials(p,fleet)
end
local function spawnDrone(p,owned,slot,origin)
 local stats=Ca.stats(data(p),owned,previewPerks(p))
 local roleName=owned.role or owned.type
 local role=RoleConfig.StudioRoles[roleName]
 local flightHeight=owned.flightHeight or (role and role.height) or Feel.FollowHeight
 -- Runtime presentation lift; never rewrite a permanent drone's base traits.
 if roleName=='Striker' then flightHeight=Feel.ReferenceFollowHeight
 elseif roleName=='Nomad' then flightHeight=RoleConfig.Prominent.Nomad.altitude
 elseif roleName~='Courier' and roleName~='Charger' then flightHeight+=1.8 end
 local hr=characterRoot(p)
 origin=origin or (hr and hr.Position) or (scene.spawnPosition or home)+Vector3.new(0,4,0)
 local followHeight=roleName=='Nomad' and flightHeight or scene.followHeight({role=roleName})
 local pos=Feel.followGoal(origin,slot,#scene.runtimeFleet(p),now,owned.base.maxStep60,roleName=='Ramiel',followHeight)
 if scene.flatFields then pos=Vector3.new(pos.X,scene.cruiseFloor(origin.Y)+scene.cubeCruiseHeight,pos.Z) end
 local model,body,emitter
 if scene.flatFields then
  model,body,emitter=World.cubeDrone(droneFolder,pos)
 else
  model,body,emitter=World.drone(droneFolder,RS:FindFirstChild('Drone'),pos,colors[owned.type] or RoleConfig.Types[roleName] and RoleConfig.Types[roleName].Color or colors.Blue,roleName=='Striker')
  if roleName~='Striker' then model,body,emitter=RoleConfig.decorate(model,roleName) end
 end
 model.Name='Drone_'..owned.id
 local d={id=owned.id,owner=p.player.UserId,owned=owned,name=owned.name,role=owned.role or owned.type,flightHeight=flightHeight,model=model,body=body,emitter=emitter,slot=slot,
  pos=pos,goal=pos,velocity=Vector3.zero,yaw=0,life=1,state='Follow',hp=stats.maxHealth,stats=stats,field=nil,target=nil,mining=false,
  -- (A random charge to start, so the crew never naps all at once: owner, Nov 29.)
  battery=stats.batteryCapacity*(.35+.65*math.random()),
  beamSince=0,readyAt=0,shotAt=0,shield=0,evade=0,commandOutAt=nil,shotSerial=0,lastShotAt=0,lastCritAt=0,forkUntil=0,chainUntil=0,
  mineCharge=0,minePulseSerial=0,minePulseAt=0,minePulseTargetId='',mineBreakSerial=0,healAt=0,chargeAt=nil,swarmTraits=Feel.swarmTraits(owned.id)}
 if roleName=='Vacuum' and not p.vacuum then p.vacuum=d end
 if roleName=='Compactor' and not p.compactor then p.compactor=d end
 drones[d.id]=d;table.insert(p.drones,d);return d
end
local function rebuildFleet(p,origin)
 for _,d in ipairs(p.drones) do if d.digJob then scene.digDrop(d) end;release(d);spend(d);drones[d.id]=nil;d.model:Destroy() end
 p.drones={};p.vacuum=nil;p.vacuumTarget=nil;p.compactor=nil
 p.nextEmptierPlan=nil
 local fleet=scene.runtimeFleet(p)
 local ids={};for _,owned in ipairs(fleet) do if owned.role=='Courier' then table.insert(ids,owned.id) end end
 if Pro.reconcileCargo(data(p),ids,scene.runStart~=nil) then p.dirty=true end
 for i,owned in ipairs(fleet) do spawnDrone(p,owned,i,origin) end
end
local function refreshStats(p)
 for _,d in ipairs(p.drones) do
  local old=d.stats.maxHealth;local stats=Ca.stats(data(p),d.owned,previewPerks(p))
  if d.hp>0 then d.hp=math.min(stats.maxHealth,math.max(1,d.hp+math.max(0,stats.maxHealth-old))) end
  d.battery=math.min(stats.batteryCapacity,(d.battery or 0)+math.max(0,stats.batteryCapacity-d.stats.batteryCapacity))
  d.stats=stats
 end
end
local function kill(d)
 if d.hp<=0 then return end
 release(d);spend(d);d.field=nil;d.autoField=nil;d.recharging=nil;d.battery=d.stats.batteryCapacity;R.reprint(d,now,C.Reprint+C.Assembly)
 d.orePickupId=nil;d.pickupAt=nil;d.oreDock=nil;d.oreYaw=nil;d.oreSeatUntil=nil;d.launchAt=nil;d.unloadAt=nil;d.deliveryArrived=false;d.deliveryRequested=false
 d.repairChargeAt=nil;d.repairTarget=nil;d.healTargetId=nil;d.healUntil=0
 d.model:SetAttribute('DeathSerial',(d.model:GetAttribute('DeathSerial') or 0)+1)
end
local function playerCanMine(p,field)
 if not field.cfg.AlwaysUnlocked and not Shops.unlocked(data(p),field.cfg.Key) then return false end
 return field.cfg.Turrets==0 or field.e.phase=='Cleared' or data(p).clearedFields[field.cfg.Key]==true
end
function scene.unlockedMiners(field)
 for _,d in pairs(drones) do
  local p=profiles[d.owner]
  if d.field==field.id and d.hp>0 and healthy(p) and data(p).clearedFields[field.cfg.Key] then return true end
 end
 return false
end
local function los(a,b,target,ignore,physicalOnly,passCrystal)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 local reference=target and target:GetAttribute('ReferenceCrystal')==true
 if physicalOnly or reference then params.RespectCanCollide=true end
 local excluded=ignore or {droneFolder}
 params.FilterDescendantsInstances=excluded
 for attempt=1,12 do
  local hit=workspace:Raycast(a,b-a,params)
  if not hit or hit.Instance==target or (target and hit.Instance:IsDescendantOf(target)) then return true end
  -- Solid to avatars, but retain the previous soft obstruction rule for
  -- reference mining beams and loose ore. Scenery and junk still block them.
  if not ((passCrystal or reference) and hit.Instance:GetAttribute('ReferenceCrystal')==true) then return false end
  if attempt==1 then excluded=table.clone(excluded) end
  table.insert(excluded,hit.Instance);params.FilterDescendantsInstances=excluded
 end
 return false
end
local function abilityLineOfSight(p,from,r)
 return los(from,r.part.Position,r.part,{droneFolder,p.player.Character})
end
scene.hazards=ToolRules.Hazards.new({players=profiles,root=characterRoot,home=home,now=function() return now end,
 clear=function(from,to,character) return los(from,to,character,{droneFolder}) end,
 -- No dying (Nov 26): a hard hit ragdolls you, drawn by WeatherView:ragdoll.
 knock=function(p,velocity) local e=net:FindFirstChild('WeatherHit');if e then e:FireClient(p.player,velocity) end end})
-- Weather and the day-night cycle (owner, Nov 24; ToolRules.Weather is
-- src/Weather.lua). One front at a time for everyone; damage only after its
-- 20 s build-up and only away from the base. For a test, set the workspace
-- attribute MA_WeatherForce to dust / ion / rain / ash / rime / clear on the server.
do
 local function event(name) local e=Instance.new('RemoteEvent');e.Name=name;e.Parent=net;return e end
 local strikeEvent,rockEvent,rockEndEvent,hitEvent=event('WeatherStrike'),event('WeatherRock'),event('WeatherRockEnd'),event('WeatherHit')
 scene.weather=ToolRules.Weather.server({players=profiles,root=characterRoot,home=home,hazards=scene.hazards,random=Random.new(),
  publish=function(key,value) workspace:SetAttribute(key,value) end,
  strike=function(position,at) strikeEvent:FireAllClients(position,at) end,
  rock=function(rock) rockEvent:FireAllClients(rock) end,
  rockEnd=function(id,position,kind) rockEndEvent:FireAllClients(id,position,kind) end,
  hit=function(p,impulse) hitEvent:FireClient(p.player,impulse) end,
  force=function()
   local kind=workspace:GetAttribute('MA_WeatherForce')
   if kind~=nil then workspace:SetAttribute('MA_WeatherForce',nil) end
   return type(kind)=='string' and kind or nil
  end,
  ground=function(position)
   local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
   local skip={droneFolder}
   for _,pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(skip,pl.Character) end end
   params.FilterDescendantsInstances=skip
   local hit=workspace:Raycast(position+Vector3.new(0,40,0),Vector3.new(0,-120,0),params)
   return hit and hit.Position or position-Vector3.new(0,3,0)
  end},workspace:GetServerTimeNow())
end
-- The weather mark ore takes right now (Workshop.WEATHER_MODS bit, 0 under a
-- clear sky). Owner, Nov 25: "modifiers from weather".
function scene.weatherMark()
 local kind=ToolRules.Weather.mark(scene.weather and scene.weather.state,now)
 return Workshop.weatherBit(kind)
end
-- The marks ore that already carries `marks` has once gathered now: each
-- front it was broken in or gathered in (two fronts stack, like any pair of
-- modifiers). Only weather bits; size and field modifiers stay as they were.
function scene.weatherMarks(marks)
 return bit32.bor(bit32.band(marks or 0,Workshop.WEATHER_BITS),scene.weatherMark())
end
scene.classicCrystal=game:GetService('ServerStorage'):FindFirstChild('MiningAwayCrystal')
RoleConfig.prepareRamielHull(RS)
if scene.runStart and scene.classicCrystal then
 scene.crystalCuts={variants={}}
 local fractures=folder(net,'CrystalFractures')
 for _,name in ipairs(CrystalCuts.variants) do
  local shape=CrystalCuts.build(name,scene.crystalCuts)
  if shape then
   scene.crystalCuts[name]=shape
   local halves=CrystalCuts.split(shape,name)
   if halves then
    halves.Parent=fractures
    table.insert(scene.crystalCuts.variants,name)
   end
  end
 end
 local shell=Instance.new('Part');shell.Shape=Enum.PartType.Ball;shell.Size=Vector3.one*6
 local geodeHalves=CrystalCuts.split(shell,'Geode');shell:Destroy()
 if geodeHalves then geodeHalves.Parent=fractures end
 local originalHalves=CrystalCuts.splitOriginal(scene.classicCrystal)
 if originalHalves then originalHalves.Parent=fractures end
 table.insert(scene.crystalCuts.variants,'Original')
 for _,name in ipairs(CrystalCuts.variants) do
  local shape=scene.crystalCuts[name]
  if shape then scene.crystalCuts[name]=CrystalCuts.inset(shape) end
 end
 scene.crystalCuts.Gem=CrystalCuts.build('Gem')
 -- Couriers show the cut cargo even while the original field is streamed out.
 local cargoShape=(scene.crystalCuts.Gem or scene.classicCrystal):Clone()
 for _,child in ipairs(cargoShape:GetChildren()) do child:Destroy() end
 cargoShape.Name='CargoCrystal';cargoShape.Parent=net
 local stoneShape=(scene.crystalCuts.Crown or scene.classicCrystal):Clone()
 for _,child in ipairs(stoneShape:GetChildren()) do child:Destroy() end
 stoneShape.Name='CargoStone';stoneShape.Parent=net
 local cuts=folder(net,'CargoStoneCuts')
 for _,name in ipairs(scene.crystalCuts.variants) do
  local template=scene.crystalCuts[name] or scene.classicCrystal
  local copy=template:Clone()
  for _,child in ipairs(copy:GetChildren()) do child:Destroy() end
  copy.Name=name;copy.Color=template.Color;copy.Parent=cuts
 end
 local palette=folder(net,'CargoFieldColors')
 for _,field in ipairs(scene.fields) do
  if Workshop.CRYSTAL_BY_MATERIAL[field.cfg.Material] then
   palette:SetAttribute(field.cfg.Material,Color3.fromRGB(table.unpack(field.cfg.Color)))
  end
 end
end
scene.chargeIndicator=scene.chargingStation and scene.chargingStation.Parent:FindFirstChild('ChargeIndicator')
local resourceSerial=0
local function nodeUsage(field)
 local count=0;for _,r in ipairs(field.resources) do if not r.paid and not r.sealedDrop then count=count+(r.kind=='Geode' and not field.cfg.ContinuousCrystals and 5 or 1) end end;return count
end
local function respawnRate(field: any)
 local count=0
 for _,d in pairs(drones) do
  local p=profiles[d.owner]
  if d.field==field.id and d.hp>0 and healthy(p) and characterRoot(p) then count+=1 end
 end
 if field.cfg.ReferenceCrystals then return 1,count end
 local tuning=RoleConfig.Mining
 return math.min(tuning.RespawnRateMaximum,tuning.RespawnRateBase+math.max(0,count-1)*tuning.RespawnRatePerDrone),count
end
function scene.poseResource(r)
 local cfg,part=r.field.cfg,r.part
 if r.kind=='Geode' then part.Size=r.fullSize;return end
 local scale=cfg.ContinuousCrystals and Feel.quarryStageShape(r.stage,r.stageCount)
  or cfg.SelectionOnly and Feel.crystalStageShape(r.stage,r.stageCount) or Feel.stageScale(r.stage,r.stageCount)
 part.Size=r.fullSize*scale*Feel.rockShape(r.slice,r.heatBand)
 part.CFrame=Feel.groundedRockFrame(r.position,part.Size,part:GetAttribute('GroundY'),r.stage,r.stageSeed,part:GetAttribute('CubicRock')==false,r.referenceCrystal,r.steady,r.variedPose)
 if r.cutOffset then part.CFrame*=CFrame.new(-part.Size*r.cutOffset) end
end
local function makeResource(field,position,kind,maxHealth,ore,visualSize,stageCount,junk,modifiers,mineral)
 maxHealth=(maxHealth-10)*(field.cfg.HealthMultiplier or 1)+10
 resourceSerial=resourceSerial+1
 local template=junk and ((field.junkTemplates and field.junkTemplates:FindFirstChild(junk.template)) or field.junk:FindFirstChild(junk.template,true))
 local original=not junk and kind=='Crystal' and ((stageCount or 3)==3 or field.cfg.SelectionOnly) and scene.classicCrystal
 local variant=original and mineral and mineral.cut
 local cut=variant and scene.crystalCuts[variant]
 local part=(template or cut or original) and (template or cut or original):Clone() or Instance.new('Part')
 if variant then part:SetAttribute('CrystalCut',variant) end
 if field.cfg.ContinuousCrystals then part:SetAttribute('QuarryCrystal',true) end
 if part:IsA('Part') then
  part.Shape=kind=='Geode' and Enum.PartType.Ball or Enum.PartType.Block
  part.TopSurface=Enum.SurfaceType.Smooth;part.BottomSurface=Enum.SurfaceType.Smooth
 end
 part:SetAttribute('CubicRock',not original and kind~='Geode')
 local reference=field.cfg.ReferenceCrystals==true and kind=='Crystal'
 local shell=kind=='Geode';local size=visualSize or (reference and 3 or (maxHealth/(shell and 37.5 or 25))*(kind=='Shard' and .8 or 1))
 local fullSize=original and original.Size*(size/3) or Vector3.one*size
 if cut then fullSize*=CrystalCuts.proportions(cut,original) end
 if mineral and mineral.large then fullSize=CrystalCuts.fieldSize(fullSize,mineral.large,mineral.spire,mineral.landmark) end
 if field.cfg.WholeField then fullSize*=math.min(1,5.8/fullSize.Magnitude) end
 local variedPose=field.cfg.ContinuousCrystals==true and kind=='Crystal' and not junk
 if variedPose then part:SetAttribute('VariedRockPose',true) end
 local steady=field.cfg.ContinuousCrystals==true and (modifiers==Mining.ROCK_MODIFIERS.Massive or stageCount==4)
 if steady then part:SetAttribute('SteadyCrystal',true) end
 local ground=field.part.Position.Y+field.part.Size.Y*.5
 -- Anchor every size to the bottom of the reference mesh at its original scale.
 if reference and not field.cfg.ContinuousCrystals then ground=position.Y+Feel.ReferenceCrystalPivot-fullSize.Y*1.5/size+.06 end
 local start=Vector3.new(position.X,ground,position.Z)
 local finish=Vector3.new(position.X,ground+fullSize.Y*.5-.06,position.Z)
 part.Name=junk and junk.name or kind;part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=not junk;part.Size=fullSize;part.Position=finish
 if junk then
  part.Transparency=0;part.CastShadow=true
  if not template then part.Color=Color3.fromRGB(unpack(junk.color));part.Material=Enum.Material.SmoothPlastic end
  part.Reflectance=0;part:SetAttribute('JunkName',junk.name)
 elseif reference then
  -- The reference clones its opaque red union with the authored finish.
  part.Color=field.color
  if not original then part.Material=Enum.Material.SmoothPlastic end
 elseif original then
  part.Color=field.cfg.Key=='Ruby' and original.Color or field.color
  part.Material=original.Material;part.MaterialVariant='';part.Reflectance=0
 else
  part.Color=shell and Color3.fromRGB(186,193,224):Lerp(field.color,.48) or Color3.fromRGB(228,239,248):Lerp(field.color,.66)
  part.Material=Enum.Material.Slate;part.Reflectance=0
  if scene.classicCrystal then part.Material=Enum.Material.SmoothPlastic
  else World.applyOreFinish(part,field.cfg.Key=='Quartz' or field.cfg.Key=='Cobalt' or field.cfg.Key=='ImpactTest') end
 end
 if part:IsA('PartOperation') then part.UsePartColor=true end
 part.Parent=field.model
 local r={id=instanceId..':r'..resourceSerial,field=field,part=part,referenceCrystal=reference,hp=maxHealth-10,maxHP=maxHealth,fullSize=fullSize,position=finish,start=start,
  slots={},limit=(shell or (not field.cfg.SelectionOnly and (stageCount or 3)>3)) and 3 or 1,kind=kind,paid=false,ore=ore,hardness=field.cfg.Hardness or 1,spawnAt=now,readyAt=now+2,stage=0,stageCount=stageCount or 3,steady=steady,variedPose=variedPose,
  stageSeed=mineral and mineral.poseSeed or seed:NextInteger(1,1000000),removeAt=nil}
 if variedPose then r.readyAt=now+Mining.FIELD_ROCK_READY_TIME end
 r.modifiers=modifiers
 if modifiers then part:SetAttribute('RockModifiers',modifiers) end
 if junk then
  r.spawnAt=now+.18*(junk.order-1)
  r.readyAt=r.spawnAt+JunkField.FallTime+JunkField.SettleTime
 end
 local frame,top=Feel.groundedRockFrame(finish,fullSize,ground,0,r.stageSeed,original~=nil and original~=false,reference,steady,variedPose)
 part.CFrame=frame
 if mineral and mineral.landmark then r.landmarkTop=top end
 if cut then
  r.cutOffset=cut.ExtentsCFrame.Position/cut.Size
  part.CFrame*=CFrame.new(-fullSize*r.cutOffset)
  part:SetAttribute('CrystalCutOffset',r.cutOffset)
 end
 if field.cfg.SelectionOnly then
  part:SetAttribute('ZoneName',field.cfg.Name or field.cfg.Key)
  part:SetAttribute('BaseOre',1)
  part:SetAttribute('OreValue',ore*(field.cfg.Value or 1))
 end
 resources[r.id]=r;table.insert(field.resources,r)
 for k,v in pairs({ResourceId=r.id,FieldId=field.id,Kind=kind,Hardness=r.hardness,HP=maxHealth,MaxHP=maxHealth,Stage=0,StageCount=r.stageCount,Mineral=field.cfg.Material or field.cfg.Key,StageSeed=r.stageSeed,SpawnAt=r.spawnAt,ReadyAt=r.readyAt,FullSize=fullSize,FullPosition=finish,StartPosition=start,ReferenceCrystal=reference,GroundY=ground,BreakSerial=0,SlotCapacity=r.limit,SlotsUsed=0}) do part:SetAttribute(k,v) end
 return r
end
function scene.resourceStation(r,slot,quarry)
 local station=Feel.mineGoal(r.position,slot,r.limit>1,r.fullSize,r.referenceCrystal,quarry or r.landmarkTop~=nil)
 if r.field.cfg.WholeField then
  local floor=r.field.part.Position.Y+r.field.part.Size.Y*.5
  return Vector3.new(station.X,math.max(floor+scene.cubeCruiseHeight,r.position.Y+r.fullSize.Y*.7+4.5),station.Z)
 end
 if r.landmarkTop and station.Y<r.landmarkTop+4.5 then
  return Vector3.new(station.X,r.landmarkTop+4.5,station.Z)
 end
 return station
end
function scene.junkLandingOccupied(position,radius)
 for _,pl in ipairs(Players:GetPlayers()) do
  local hr=pl.Character and pl.Character:FindFirstChild('HumanoidRootPart')
  if hr and math.abs(hr.Position.Y-position.Y)<10 then
   local dx,dz=hr.Position.X-position.X,hr.Position.Z-position.Z
   if dx*dx+dz*dz<(radius+2)^2 then return true end
  end
 end
 return false
end
function scene.rockCanSolidify(r,players)
 -- Do not turn on a growing collider inside a character. Use the current
 -- staged envelope, not the larger reservation footprint or the final size.
 local part=r.part;local half=part.Size*.5
 for _,player in ipairs(players) do
  local hr=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
  if hr then
   local localPosition=part.CFrame:PointToObjectSpace(hr.Position)
   if math.abs(localPosition.X)<half.X+1.2 and math.abs(localPosition.Z)<half.Z+1.2
    and localPosition.Y>-half.Y-1.5 and localPosition.Y<half.Y+2.9 then return false end
  end
 end
 return true
end
function scene.replenishJunk(field)
 if now<(field.nextJunkDrop or 0) then return end
 local occupied,available={},0
 for _,r in ipairs(field.resources) do
  if not r.paid and r.part.Parent then
   local p=field.part.CFrame:PointToObjectSpace(r.position)
   table.insert(occupied,{x=p.X,z=p.Z,radius=r.fullSize.Magnitude*.5})
   if not next(r.slots) then available+=1 end -- Includes incoming work.
  end
 end
 if available>JunkField.LowWork or #occupied>=JunkField.Cap then return end
 field.nextJunkDrop=now+2.4
 local clearance=RaycastParams.new();clearance.FilterType=Enum.RaycastFilterType.Exclude
 local excluded={droneFolder}
 for _,pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(excluded,pl.Character) end end
 clearance.FilterDescendantsInstances=excluded
 local top=field.part.Position.Y+field.part.Size.Y*.5
 local props=field.junkProps or JunkField.Props
 for order=1,math.min(JunkField.BatchSize,JunkField.Cap-#occupied) do
  local index=(field.junkSerial or 0)%#props+1
  local spec=table.clone(props[index]);spec.order=order
  local radius=Vector3.one.Magnitude*spec.size*.5
  local spot=ResourcePlacement.sample(field.part.Size.X,field.part.Size.Z,radius,occupied,
   function(a,b) return seed:NextNumber(a,b) end,function(x,z)
    local center=field.part.CFrame:PointToWorldSpace(Vector3.new(x,0,z))
    if scene.junkLandingOccupied(center,radius) then return false end
    -- Test support and the whole approach envelope against the authored map.
    for sx=-1,1 do for sz=-1,1 do
     local origin=Vector3.new(center.X+sx*radius,top+JunkField.DropHeight+radius,center.Z+sz*radius)
     local hit=workspace:Raycast(origin,Vector3.new(0,top-.25-origin.Y,0),clearance)
     if not hit or hit.Instance~=field.part then return false end
    end end
    return true
   end)
  if spot then
   local position=field.part.CFrame:PointToWorldSpace(Vector3.new(spot.x,0,spot.z))
   makeResource(field,position,'Junk',spec.work+10,spec.ore,spec.size,3,spec)
   table.insert(occupied,spot);field.junkSerial=(field.junkSerial or 0)+1
  end
 end
end
scene.modifierRandom=Random.new()
local function spawnResource(field,forceKind,prepareOnly,plan,nearPin,ordinaryOnly,vacancy)
 local usage=nodeUsage(field);if usage>=field.cfg.Count then return false end
 local kind=forceKind or ((not field.cfg.SelectionOnly and field.id>1 and field.cfg.Count-usage>=5 and seed:NextNumber()<.12) and 'Geode' or 'Crystal')
 if kind=='Geode' and not field.cfg.ContinuousCrystals and field.cfg.Count-usage<5 then kind='Crystal' end
 -- Crystal Run mines ordinary rocks; geodes are discoveries left by completed cuts.
 if field.cfg.ContinuousCrystals then kind='Crystal' end
 local reference=field.cfg.ReferenceCrystals==true and kind=='Crystal'
 local boulder=not field.cfg.ReferenceCrystals and not prepareOnly and not plan and kind=='Crystal' and (usage==0 or seed:NextNumber()<Mining.BOULDER_CHANCE)
 local clearance=RaycastParams.new();clearance.FilterType=Enum.RaycastFilterType.Exclude
 local excluded={field.model,droneFolder}
 for _,player in ipairs(Players:GetPlayers()) do if player.Character then table.insert(excluded,player.Character) end end
 clearance.FilterDescendantsInstances=excluded
 local fieldTop=field.part.Position.Y+field.part.Size.Y/2
 local continuous=field.cfg.ContinuousCrystals==true
 local landmark=vacancy and vacancy.landmark
 local mineral=plan and plan.mineral or vacancy and vacancy.landmarkMineral
 if not mineral then
  local roll=seed:NextInteger(landmark and 97 or 50,100)
  mineral=if continuous and kind=='Geode' then Mining.geode(roll,field.cfg.Hardness,field.cfg.Ore)
   elseif continuous then Mining.fieldCrystal(roll,field.cfg.Hardness,field.cfg.Ore)
   elseif reference and field.cfg.SelectionOnly and field.cfg.Hardness>1 then Mining.deepCrystal(roll,field.cfg.Hardness,field.cfg.Ore)
   else Mining.resource(roll,kind,field.cfg.Hardness)
  if continuous and kind~='Geode' then
   mineral.spire=roll%3==0
   mineral.poseSeed=seed:NextInteger(1,1000000)
   mineral.landmark=landmark and landmark.shape
   if scene.classicCrystal and scene.crystalCuts then
    local available=scene.crystalCuts.variants
    local choices=landmark and CrystalCuts.landmarkCuts[landmark.shape]
     or CrystalCuts.mineralCuts[field.cfg.Material or field.cfg.Key] or available
    local cut=choices[seed:NextInteger(1,#choices)]
    mineral.cut=if table.find(available,cut) then cut else available[seed:NextInteger(1,#available)]
   end
  end
 end
 local ordinarySize=reference and not continuous and (not field.cfg.SelectionOnly or field.cfg.Hardness<=1) and 3 or mineral.size*(boulder and Mining.BOULDER_SIZE or 1)
 local massive=if plan then plan.massive else not landmark and not ordinaryOnly and field.cfg.RockModifiers and kind=='Crystal'
  and scene.modifierRandom:NextNumber()<Mining.MASSIVE_CHANCE
 if continuous and massive and mineral.stages<4 then
  local large=Mining.fieldCrystal(100,field.cfg.Hardness,field.cfg.Ore)
  mineral=table.clone(mineral)
  mineral.size=large.size;mineral.stages=large.stages;mineral.work=large.work;mineral.ore=large.ore;mineral.large=1
  ordinarySize=mineral.size
 end
 local visualSize=ordinarySize*(massive and not continuous and Mining.MASSIVE_SCALE or 1)
 local original=kind=='Crystal' and not boulder and scene.classicCrystal
 local dimensions=original and original.Size*(visualSize/3) or Vector3.one*visualSize
 if continuous and kind~='Geode' then
  local cut=mineral.cut and scene.crystalCuts[mineral.cut]
  if cut then dimensions*=CrystalCuts.proportions(cut,original) end
  dimensions=CrystalCuts.fieldSize(dimensions,mineral.large,mineral.spire,mineral.landmark)
 end
 local radius=if continuous and kind=='Geode' then dimensions.X*.56
  elseif continuous then ResourcePlacement.leaningRadius(dimensions.X,dimensions.Y,dimensions.Z,Feel.rockLean(mineral.poseSeed))
  else ResourcePlacement.radius(dimensions.X,dimensions.Y,dimensions.Z,kind,reference)
 local patch=field.part
 local preferred,bounds=landmark,nil
 local siteIndex
 if field.cfg.WholeField then
  local used={}
  for _,r in ipairs(field.resources) do
   if r.siteIndex and (not r.paid or now<(r.splitAt or 0)) then used[r.siteIndex]=true end
  end
  local wanted=plan and plan.siteIndex or vacancy and vacancy.siteIndex
  if wanted and not used[wanted] then siteIndex=wanted end
  if not siteIndex then
   for slot=1,#field.rockSites do if not used[slot] then siteIndex=slot;break end end
  end
  if not siteIndex then return false end
  preferred=field.rockSites[siteIndex]
 end
 if plan and not preferred then
  local p=patch.CFrame:PointToObjectSpace(plan.spot)
  preferred={x=p.X,z=p.Z}
 end
 if nearPin and not preferred then
  local frame=patch.CFrame
  local center=frame:PointToObjectSpace(nearPin.center)
  local right,look=frame.RightVector,frame.LookVector
  local x=nearPin.half*(math.abs(right.X)+math.abs(right.Z))
  local z=nearPin.half*(math.abs(look.X)+math.abs(look.Z))
  bounds={minX=center.X-x,maxX=center.X+x,minZ=center.Z-z,maxZ=center.Z+z}
 end
 local occupied={}
 for _,r in ipairs(field.resources) do
  if r.sealedDrop or r.landmark or (r.paid and (r.splitAt or 0)<=now) then continue end
  local p=patch.CFrame:PointToObjectSpace(r.position)
  local reserved=r.placementRadius
  if not reserved and (not reference or continuous or field.cfg.SelectionOnly and field.cfg.Hardness>1) then
   reserved=ResourcePlacement.radius(r.fullSize.X,r.fullSize.Y,r.fullSize.Z,r.kind,reference)
  end
  occupied[#occupied+1]={x=p.X,z=p.Z,radius=reserved}
 end
 for site,reservation in pairs(field.landmarkReserves or {}) do
  if site~=landmark then table.insert(occupied,reservation) end
 end
 for _,t in ipairs(field.turrets) do
  local p=patch.CFrame:PointToObjectSpace(t.body.Position)
  occupied[#occupied+1]={x=p.X,z=p.Z,radius=math.max(4,ResourcePlacement.radius(t.body.Size.X,t.body.Size.Y,t.body.Size.Z))}
 end
 local integerGrid=reference and not continuous
 if continuous and not field.cfg.WholeField and not field.crystalLayout then
  field.crystalLayout=ResourcePlacement.crystalLayout(patch.Size.X,patch.Size.Z,patch:GetAttribute('CrystalZone') or 1)
 end
 local layout=continuous and field.crystalLayout or nil
 local function draw(a,b)
   if integerGrid then return seed:NextInteger(a,b) end
   return seed:NextNumber(a,b)
 end
 local function clear(x,z)
   local candidate=patch.CFrame:PointToWorldSpace(Vector3.new(x,0,z))
   if nearPin and not Mining.selectorContains(nearPin.center,nearPin.half,candidate) then return false end
   -- Sample the rock's turn clearance against authored fixtures and scenery.
   local height=field.cfg.SelectionOnly and math.max(20,dimensions.Y+radius+1) or 64
   for _,offset in ipairs({Vector3.zero,Vector3.new(-.707,0,-.707),Vector3.new(.707,0,-.707),Vector3.new(-.707,0,.707),Vector3.new(.707,0,.707)}) do
    local origin=Vector3.new(candidate.X,field.center.Y+height,candidate.Z)+offset*radius
    if workspace:Raycast(origin,Vector3.new(0,fieldTop+.05-origin.Y,0),clearance) then return false end
    if field.cfg.SelectionOnly and workspace:Raycast(Vector3.new(origin.X,fieldTop-.05,origin.Z),Vector3.new(0,height-1,0),clearance) then return false end
   end
   return true
 end
 local selected=siteIndex and preferred or nil
 if layout and vacancy and vacancy.position and not preferred then
  local p=patch.CFrame:PointToObjectSpace(vacancy.position)
  selected=ResourcePlacement.sample(patch.Size.X,patch.Size.Z,radius,occupied,draw,clear,
   {x=p.X,z=p.Z},false,nil,nil,layout)
 end
 selected=selected or ResourcePlacement.sample(patch.Size.X,patch.Size.Z,radius,occupied,draw,clear,preferred,integerGrid,nil,bounds,layout)
 local spot=selected and patch.CFrame:PointToWorldSpace(Vector3.new(selected.x,0,selected.z))
 if not spot then
  if massive and not plan then return spawnResource(field,kind,prepareOnly,nil,nearPin,true,vacancy) end
  return false
 end
 if prepareOnly then return true,1,{spot=spot,field=field.id,mineral=mineral,massive=massive,siteIndex=siteIndex} end
 local work=mineral.work*(boulder and Mining.BOULDER_WORK or 1)
 local ore=(mineral.ore or field.cfg.Ore)*(boulder and Mining.BOULDER_WORK or 1)
 local resource=makeResource(field,spot,kind,work+10,ore,visualSize,boulder and 7 or mineral.stages or field.cfg.Cracks or 3,nil,
  massive and Mining.ROCK_MODIFIERS.Massive or nil,mineral)
 if continuous then resource.placementRadius=radius end
 resource.siteIndex=siteIndex
 if landmark then
  field.landmarkReserves[landmark]=selected
  resource.landmark=landmark;resource.landmarkMineral=mineral
 end
 return true,kind=='Geode' and not continuous and 5 or 1,resource
end
function scene.respawnEarlier(a,b) return a.at<b.at end
function scene.rockInSquare(square,rock)
 return square.field==rock.field and Mining.selectorContains(square.center,square.half,rock.position)
end
function scene.stepRockModifiers(field)
 local random=scene.modifierRandom
 local nextAt=field.nextModifierAt
 if nextAt and now<nextAt then return end
 local crews={}
 for _,p in pairs(profiles) do
  local rootPart=healthy(p) and characterRoot(p)
  if rootPart and nearMiningField(rootPart.Position,field) then table.insert(crews,{root=rootPart,pin=p.miningSquare}) end
 end
 if #crews==0 then field.nextModifierAt=nil;return end
 if not nextAt then field.nextModifierAt=now+random:NextNumber(5,9);return end
 local bits=Mining.ROCK_MODIFIERS
 local modifier=random:NextNumber()<.6 and bits.Charged or bits.Frosted
 local best,bestScore,active=nil,0,0
 for _,rock in ipairs(field.resources) do
  if rock.paid or rock.kind~='Crystal' or not rock.part.Parent then continue end
  if bit32.btest(rock.modifiers or 0,modifier) then active+=1;continue end
  if rock.cargoProduced or rock.clusterShot or now<rock.readyAt then continue end
  local weight=0
  for _,crew in ipairs(crews) do
   if (rock.position-crew.root.Position).Magnitude<=46 then
    weight=math.max(weight,crew.pin and scene.rockInSquare(crew.pin,rock) and 5 or 1)
   end
  end
  if weight>0 then
   -- Favor the current work and let a few events visibly layer.
   if rock.modifiers then weight*=2 end
   local score=random:NextNumber()^(1/weight)
   if not best or score>bestScore then best,bestScore=rock,score end
  end
 end
 if active<6 and best then
  best.modifiers=bit32.bor(best.modifiers or 0,modifier)
  best.part:SetAttribute(modifier==bits.Charged and 'ChargedAt' or 'FrostedAt',now)
  best.part:SetAttribute('RockModifiers',best.modifiers)
 end
 field.nextModifierAt=now+random:NextNumber(14,24)
end
function scene.replacementDue(field,vacancy)
 return vacancy and now>=(vacancy.regrowAt or 0) and field.respawnClock>=vacancy.at
end
function scene.replacementSquare(field,vacancy)
 local owner=vacancy.owner and profiles[vacancy.owner]
 local square=owner and not owner.leaving and owner.miningSquare
 if square and square.field==field and Mining.selectorContains(square.center,square.half,vacancy.position) then return square end
 return nil
end
function scene.spawnReplacement(field,kind,vacancy)
 if vacancy.landmark then return spawnResource(field,'Crystal',false,nil,nil,true,vacancy) end
 local square=scene.replacementSquare(field,vacancy)
 if square then
  -- Give a cleared pin two cuts to return to. Once it has mature work,
  -- replenish the rest of the field through ordinary placement.
  local growing=0
  for _,r in ipairs(field.resources) do
   if not r.paid and r.part.Parent and scene.rockInSquare(square,r) then
    growing+=1
    if now>=r.readyAt or growing>=2 then return spawnResource(field,kind,false,nil,nil,nil,vacancy) end
   end
  end
  local spawned,cost=spawnResource(field,kind,false,nil,square,nil,vacancy)
  if spawned then return true,cost end
 end
 return spawnResource(field,kind,false,nil,nil,nil,vacancy)
end
local function seedField(field)
 for _,r in ipairs(field.resources) do
  for id in pairs(r.slots) do if drones[id] then release(drones[id]) end end
  resources[r.id]=nil;r.part:Destroy()
 end
 field.resources={};field.respawnQueue={};field.respawnClock=now
 if field.cfg.WholeField then
  local bed=field.part
  field.rockSites=ResourcePlacement.squareRockSites(bed.Size.X,bed.Size.Z,bed:GetAttribute('CrystalZone') or 1)
 elseif field.cfg.ContinuousCrystals then
  local patch=field.part
  field.crystalLayout=ResourcePlacement.crystalLayout(patch.Size.X,patch.Size.Z,patch:GetAttribute('CrystalZone') or 1)
  field.landmarkReserves={}
  for _,site in ipairs(field.crystalLayout.landmarks) do
   spawnResource(field,'Crystal',false,nil,nil,true,{landmark=site})
  end
 end
 local budget=field.cfg.Count*(field.cfg.ContinuousCrystals and 2 or 1)
 for _=1,budget do
  if nodeUsage(field)>=field.cfg.Count then break end
  if not spawnResource(field) and not field.cfg.ContinuousCrystals then break end
 end
 -- A blocked initial sampling pass must not permanently strand a safe field.
 -- Reserve one retry token for each missing unit of the population budget;
 -- geodes already count as five units through nodeUsage.
 for _=1,math.max(0,field.cfg.Count-nodeUsage(field)) do
  table.insert(field.respawnQueue,{at=now+2})
 end
end
local function restoreTurrets(field)
 for _,t in ipairs(field.turrets) do
  t.hp=field.cfg.TurretHP;t.nextShot=now+1;t.fireAt=nil;t.lock=nil;t.aim=nil;t.shotSerial=0
  t.awake=false;t.deathAt=nil;t.watcher=nil
  t.model:SetAttribute('Awake',false);t.model:SetAttribute('WakeAt',0);t.model:SetAttribute('ActivateAt',0);t.model:SetAttribute('DeathAt',0)
  t.model:SetAttribute('WakeAim',nil);t.model:SetAttribute('WatchPosition',nil);t.model:SetAttribute('Aim',nil)
  for part,transparency in pairs(t.originalTransparency) do if part.Parent then part.Transparency=transparency end end
  t.model:SetAttribute('HP',t.hp);t.model:SetAttribute('Telegraph',false);t.model:SetAttribute('Dead',false);t.model:SetAttribute('ShotSerial',0)
 end
end
local function wakeTurrets(field: any,pl: any)
 local hr=pl and pl.Character and pl.Character:FindFirstChild('HumanoidRootPart')
 for _,t in ipairs(field.turrets) do
  if not t.awake and t.hp>0 then
   t.awake=true;t.watcher=pl and pl.UserId
   t.model:SetAttribute('WakeAt',now);t.model:SetAttribute('ActivateAt',now+2.15)
   t.model:SetAttribute('WakeAim',hr and hr.Position or field.center)
   t.model:SetAttribute('WatchPosition',hr and hr.Position or field.center)
   t.model:SetAttribute('Awake',true)
  end
 end
end
local function publishTurretHealth(t: any)
 if t.hp<=0 and not t.deathAt then
  t.deathAt=now;t.model:SetAttribute('DeathAt',now)
  t.fireAt=nil;t.lock=nil;t.aim=nil;t.model:SetAttribute('Telegraph',false)
  for _,d in pairs(drones) do
   if d.combatTarget==t or d.chargeTarget==t then release(d);if d.hp>0 then d.state='Travel' end end
  end
 end
 t.model:SetAttribute('HP',t.hp);t.model:SetAttribute('Dead',t.hp<=0)
end
for _,f in ipairs(scene.fields) do
 local settings=table.clone(C);settings.EncounterPrefix=instanceId..':field:'..f.id
 local field={id=f.id,cfg=f.cfg,center=f.center,part=f.part,model=f.model,color=Color3.fromRGB(unpack(f.cfg.Color)),resources={},turrets={},respawnQueue={},e=R.newEncounter(settings)}
 field.model:SetAttribute('Hardness',f.cfg.Hardness or 1);field.model:SetAttribute('OreValue',f.cfg.Value)
 for n=1,f.cfg.Turrets do
  local pos=f.center+Vector3.new((n-(f.cfg.Turrets+1)/2)*17,f.part.Size.Y/2+.5,-f.part.Size.Z*.32)
  local model,body,emitter=World.turret(f.model,scene.turretTemplate,pos,Color3.fromRGB(210,100,145))
  model.Name='Pyramid_'..n;model:SetAttribute('TurretId',instanceId..':field:'..f.id..':turret:'..n);model:SetAttribute('FieldId',f.id);model:SetAttribute('Turret',true);model:SetAttribute('MaxHP',f.cfg.TurretHP)
  local t={model=model,body=body,emitter=emitter,hp=f.cfg.TurretHP,nextShot=0,fireAt=nil,lock=nil,shotSerial=0}
  -- An invisible queryable proxy binds damage/raycasting to the actual authored pyramid.
  t.hitbox=body;t.originalTransparency={}
  for _,v in ipairs(model:GetDescendants()) do if v:IsA('BasePart') then t.originalTransparency[v]=v.Transparency end end
  table.insert(field.turrets,t)
 end
 if f.cfg.Turrets==0 then field.e.phase='Safe' end
 -- All playable fields use mineral rocks, including Studio preview. Photo and
 -- pattern templates remain available in the authored waterfront display.
 field.model:SetAttribute('JunkClearing',field.junk~=nil)
 field.model:SetAttribute('JunkTheme',field.junkTheme)
 table.insert(patches,field);scene.patchById[f.id]=field;restoreTurrets(field)
 if f.cfg.WholeField then table.insert(scene.squareFields,f.part) end
 if field.junk then
  field.nextJunkDrop=now+2.4
 else seedField(field) end
 field.model:SetAttribute('AlwaysUnlocked',field.cfg.AlwaysUnlocked==true)
end
-- (Owner, Nov 30: "fix z fighting in the main world".) The hub's Plaza and
-- the station slabs were authored with their tops at 4.14 and the paths
-- under them at 4.13: one hundredth of a stud apart, and two colours
-- flickered wherever a path ran under one. They stand .08 higher now
-- (before the kiosks are set on them, which read the slab tops). Only a
-- piece still that close to a path's top moves, so this never adds up.
function scene.liftHubLandings()
 local map=scene.map;if not map then return end
 local square=map:FindFirstChild('HubSquare',true)
 local path=square and square:FindFirstChild('Path')
 if not (path and path:IsA('BasePart')) then return end
 local pathTop=path.Position.Y+path.Size.Y/2
 for _,c in ipairs(map:GetDescendants()) do
  if c:IsA('Part') and (c.Name=='Plaza' or (c.Name:match('Slab$') and c.Name~='TestBedSlab')) then
   local top=c.Position.Y+(c.Shape==Enum.PartType.Cylinder and c.Size.X or c.Size.Y)/2
   if math.abs(top-pathTop)<.06 then c.CFrame=c.CFrame+Vector3.new(0,pathTop+.09-top,0) end
  end
 end
end
pcall(scene.liftHubLandings)
-- Visible depot counters, shared with edit-time and in-session repair tooling.
local shopStations=ShopStands.mount(scene.map,home,scene.packStation)
-- Only the shop, the seller and the drone bay stand in the hub (owner, Nov 29).
do local ok,err=pcall(ShopStands.hub,scene.map,scene.packStation);if not ok then warn('[Hub] '..tostring(err)) end end
-- The Merge Machine beside the Drone Bay (owner, Dec 6): each press's hold
-- prompt merges two cores of its colour (scene.mergeAt).
do
 local ok,station,presses=pcall(ShopStands.mergeStation,scene.map,Shops.Items.CORES,Shops.Items.MERGE_AT)
 if ok and station then
  scene.mergeStation=station
  for level,press in pairs(presses) do
   press.prompt.Triggered:Connect(function(player)
    local p=profiles[player.UserId]
    if p then scene.mergeAt(p,level) end
   end)
  end
 else warn('[Merge Machine] '..tostring(station)) end
end
-- The Research Station (owner, Dec 8; Items.lab, ResearchView): its own
-- building in the hub with a large vial over it (ShopStands.researchStation).
do
 local ok,station=pcall(ShopStands.researchStation,scene.map)
 if ok and station then scene.labStation=station else warn('[Research Station] '..tostring(station)) end
end
-- The Deco Shop (owner, Dec 8; Shops.Decor, DecorView): a pink greenhouse
-- in the hub with a blossom tree through its roof (ShopStands.decorStation).
do
 local ok,station=pcall(ShopStands.decorStation,scene.map)
 if ok and station then scene.decorStation=station else warn('[Deco Shop] '..tostring(station)) end
end
if scene.converter then task.spawn(ShopStands.sellKiosk,scene.map,scene.converter) end
-- The Roller (owner, Dec 6: "this will replace the hoverboard"; Shops.RollerMount):
-- a body wearing a Roller shell gives you a big ball to ride that rolls
-- after you (scene.helpers' `rollers`). While you are up on the sky station
-- it waits on the ground by the middle extraction pad, and comes to you when
-- you land. And ("also spawn it in the hub ... like at the bottom") the hub
-- has one parked where the bike was: a showpiece since Dec 8 (owner: "make
-- sure that it is a shell you buy"); its E points at the Shell Shop.
scene.skyHub=Config.DigCube.HUB_GROUND_R<=0
do local ok,res=pcall(Shops.RollerMount.serve,{parent=scene.map,
 park=scene.skyHub and Vector3.new(-14,Config.DigCube.GROUND+2,10) or (scene.spawnPosition or home),
 inSky=function(y) return Config.DigCube.inSky(y) end,
 -- (The hub's ball is a showpiece: its E points you at the shell.)
 hubAsk=function(player) local p=profiles[player.UserId];if p then notice(p,'Buy a Roller Shell at the Shell Shop to ride one') end end})
 if ok then scene.rollers=res else warn('[Roller] '..tostring(res)) end
end
-- The extraction pads (Shops.SkyStation): the way back up to the station.
if scene.skyHub then local ok,err=pcall(Shops.SkyStation.mount,Config.DigCube,scene.map);if not ok then warn('[SkyStation] '..tostring(err)) end end
-- The ground sell station by the middle pad (owner, Dec 4; DigCube.SELL): you, towed
-- gems and the selling drones sell there as at the station's kiosk.
if scene.skyHub then
 -- The landing plot: a thin stone slab over the ground's skin (DigCube.LANDING).
 local L=Config.DigCube.LANDING
 local slab=Instance.new('Part');slab.Name='LandingPlot';slab.Shape=Enum.PartType.Cylinder;slab.Anchored=true
 slab.CanCollide=false;slab.CanQuery=false;slab.CanTouch=false;slab.CastShadow=false
 slab.Material=Enum.Material.SmoothPlastic;slab.Color=Color3.fromRGB(L.color[1],L.color[2],L.color[3])
 slab.Size=Vector3.new(.12,L.r*2,L.r*2);slab.CFrame=CFrame.new(0,Config.DigCube.GROUND+.06,0)*CFrame.Angles(0,0,math.pi/2)
 slab.Parent=scene.map
 local G=Config.DigCube.SELL
 local ok,made=pcall(ShopStands.groundSell,scene.map,Vector3.new(G.x,Config.DigCube.GROUND,G.z),Vector3.zero)
 if ok then scene.groundSell=made else warn('[GroundSell] '..tostring(made)) end
end
local prices={};for _,field in ipairs(patches) do prices[field.cfg.Material or field.cfg.Key or field.cfg.Name]=field.cfg.Value end
local discoveries=DiscoveryService.new(root,RoleConfig.Discoveries,function(player)
 if scene.runStart then return nil end
 local p=profiles[player.UserId];if not healthy(p) then return nil end
 local hr=characterRoot(p);if not hr then return nil end
 return {root=hr,runId=data(p).run.id,
  roll=function(tier,roll,choice)
   local kind=Consumables.onRock(data(p).consumables,tier,roll,choice)
   p.dirty=true;p.publishDirty=true
   return kind,kind and Consumables.ITEMS[kind]
  end,
  collect=function(kind)
   if not healthy(p) or not Consumables.collect(data(p).consumables,kind) then return false end
   p.dirty=true;p.publishDirty=true;return true
  end,
  clearPath=function(position,part) return los(position,hr.Position,hr.Parent,{part,droneFolder}) end}
end)
local pickupFolder=folder(root,'OrePickups')
local pickups={}
local pickupSerial=0
function scene.oreExpired(drop,at)
 -- (A gem on someone's tether rope never expires while they tow it.)
 if drop.towedBy and at-(drop.towedAt or 0)<6 then return false end
 return scene.oreTimedMods(drop)==0 and OreDrops.expired(drop.refreshedAt or drop.spawnAt,at,drop.returnUntil)
end
-- The modifiers that keep a drop waiting (a dig gem's own rolled size and
-- trait do not: it still waits its gemWait like any gem).
function scene.oreTimedMods(drop)
 local m=drop.modifiers or 0
 if drop.digRoll then m=bit32.band(m,bit32.bnot(drop.digRoll.mask)) end
 return m
end
function scene.outsidePickupBed(field,position)
 local point=field.CFrame:PointToObjectSpace(position)
 return math.abs(point.X)>field.Size.X*.5 or math.abs(point.Z)>field.Size.Z*.5
end
function scene.pickupFloorBelow(position)
 local include={scene.map};local base=workspace:FindFirstChild('Baseplate');if base then table.insert(include,base) end
 for _,field in ipairs(scene.fields) do table.insert(include,field.part) end
 local query=RaycastParams.new();query.FilterType=Enum.RaycastFilterType.Include;query.FilterDescendantsInstances=include;query.RespectCanCollide=true
 local hit=workspace:Raycast(position+Vector3.yAxis*2,Vector3.new(0,-66,0),query)
 return hit and hit.Position.Y+.22
end
function scene.spawnOrePickup(template,drop,position,velocity,color)
 pickupSerial+=1
 local launchAt=now
 if drop.finishing and not drop.stone then
  local splitAt=template:GetAttribute('CrystalSplitAt') or now
  launchAt=splitAt+OreDrops.REWARD_DELAY
 end
 drop.launchAt=launchAt
 if drop.raw and (drop.rareGem or drop.lucky) then drop.returnUntil=math.max(drop.returnUntil or 0,launchAt+OreDrops.GEM_LIFETIME) end
 if drop.oreArc and not drop.compacted then
  if not drop.stone then template=scene.crystalCuts and scene.crystalCuts.Gem or template end
  local arc=OreDrops.rawArc(position.X,position.Y,position.Z,velocity.X,velocity.Y,velocity.Z,drop.floor)
  local landing=Vector3.new(arc.landX,arc.floor,arc.landZ)
  if drop.fieldPart and scene.outsidePickupBed(drop.fieldPart,landing) then
   local lowerFloor=scene.pickupFloorBelow(landing)
   if lowerFloor and lowerFloor<drop.floor then
    drop.floor=lowerFloor
    arc=OreDrops.rawArc(position.X,position.Y,position.Z,velocity.X,velocity.Y,velocity.Z,drop.floor)
   end
  end
  drop.arc=arc
 end
 local chip=template:Clone();for _,child in ipairs(chip:GetChildren()) do child:Destroy() end
 for key in pairs(chip:GetAttributes()) do chip:SetAttribute(key,nil) end
 chip.Name=drop.raw and (drop.compacted and 'PressedCargo' or 'RawCrystalCargo') or 'OreFragment'
 chip.Size=drop.raw and Vector3.new(table.unpack(drop.compacted and Workshop.BLOCK_SIZE or Workshop.ROCK_SIZE)) or Vector3.new(.97,.73,.88)
 if drop.digRoll then chip.Size*=Config.DigCube.gemScale(drop.digRoll.kg);chip:SetAttribute('GemWeight',drop.digRoll.kg)
  -- (A pulled geode lies as big as its crystal was: scene.geodeOre.)
  if drop.chipSize then chip.Size=drop.chipSize end
 elseif drop.raw and not drop.compacted then chip.Size*=Mining.ORE_SIZE_SCALE[Mining.sizeTier(drop.modifiers)] end
 chip.Position=position
 chip.Color=color
 chip.Material=drop.compacted and Enum.Material.Metal or Enum.Material.SmoothPlastic
 chip:SetAttribute('StoneCargo',drop.stone==true);chip:SetAttribute('RareGemReward',drop.rareGem==true)
 if drop.lucky then chip:SetAttribute('LuckyMultiplier',drop.lucky) end
 if drop.stone then chip.Color=drop.compactorOutput and color or Color3.fromRGB(88,84,81):Lerp(color,.32);chip.Material=Enum.Material.Slate end
 chip.MaterialVariant='';chip.Reflectance=(drop.compacted or drop.stone) and 0 or Workshop.RAW_CRYSTAL_REFLECTANCE
 if drop.raw then
  chip:SetAttribute('PhysicalCargo',true)
  chip:SetAttribute('CargoValue',drop.value)
 end
 chip.Anchored=true;chip.CanCollide=false;chip.CanTouch=false;chip.CanQuery=false;chip.Transparency=0
 chip:SetAttribute('Owner',drop.owner);chip:SetAttribute('RunId',drop.runId);chip:SetAttribute('Units',drop.units);chip:SetAttribute('Mineral',drop.material)
 if drop.modifiers and drop.modifiers~=0 then chip:SetAttribute('RockModifiers',drop.modifiers) end
 -- A dig gem is taken by the vacuum only (DigVacuum; 'VacuumGem').
 if drop.digTier then chip:SetAttribute('DigGem',true) end
 -- (A pulled geode's ore: its odds and modifiers for its label, PickupView.)
 if drop.oreOdds then chip:SetAttribute('OreOdds',drop.oreOdds);chip:SetAttribute('OreMods',drop.oreMods or '');chip:SetAttribute('GeodeOre',true) end
 -- (Its ore's name, for the catch card over it: PickupView, OreModFX.catch.)
 if drop.oreName then chip:SetAttribute('OreName',drop.oreName) end
 if drop.oreStarMax and drop.oreStarMax>0 then chip:SetAttribute('OreStars',drop.oreStars or 0);chip:SetAttribute('OreStarMax',drop.oreStarMax) end
 chip:SetAttribute('SpawnAt',launchAt);chip:SetAttribute('ExpiresAt',scene.oreTimedMods(drop)==0 and OreDrops.deadline(launchAt,drop.returnUntil) or nil);chip:SetAttribute('FloorY',drop.floor);chip:SetAttribute('Homing',false)
 chip:SetAttribute('PickupId',pickupSerial);chip:SetAttribute('Position',position);chip:SetAttribute('Velocity',velocity);chip:SetAttribute('SnapshotAt',launchAt)
 if drop.oreArc then
  chip:SetAttribute('OreLaunchOrigin',position)
  chip:SetAttribute('OreLaunchVelocity',velocity)
  if drop.arc then chip:SetAttribute('CleanCargoArc',true) end
  if drop.geode then chip:SetAttribute('GeodeGem',true) end
 end
 chip.Parent=pickupFolder
 drop.part=chip;drop.x=position.X;drop.y=position.Y;drop.z=position.Z
 drop.vx=velocity.X;drop.vy=velocity.Y;drop.vz=velocity.Z;drop.age=0;drop.spawnAt=launchAt
 drop.publishedPosition=position;drop.publishedVelocity=velocity
 drop.publishedHoming=false;drop.publishedFloor=drop.floor
 pickups[pickupSerial]=drop
end
function scene.snapshotOrePickup(drop)
 drop.snapshotAt=now+C.Snapshot
 local part=drop.part
 local position=drop.publishedPosition
 local velocity=drop.publishedVelocity
 local moved=not position or position.X~=drop.x or position.Y~=drop.y or position.Z~=drop.z
 local accelerated=not velocity or velocity.X~=drop.vx or velocity.Y~=drop.vy or velocity.Z~=drop.vz
 local homing=drop.homing==true
 local dronePull=homing and drop.dronePull==true
 if not moved and not accelerated and homing==drop.publishedHoming
  and dronePull==(drop.publishedDronePull==true) and drop.pressSocket==drop.publishedSocket and drop.floor==drop.publishedFloor then return end
 if moved then
  position=Vector3.new(drop.x,drop.y,drop.z)
  part.Position=position;part:SetAttribute('Position',position)
 end
 if accelerated then
  velocity=Vector3.new(drop.vx,drop.vy,drop.vz)
  part:SetAttribute('Velocity',velocity)
 end
 if homing~=drop.publishedHoming then part:SetAttribute('Homing',homing) end
 if dronePull~=(drop.publishedDronePull==true) then part:SetAttribute('DronePull',dronePull) end
 if drop.arcEnded and not drop.publishedArcEnd then
  drop.publishedArcEnd=true;part:SetAttribute('CargoArcEnded',true)
 end
 drop.publishedPosition=position;drop.publishedVelocity=velocity
 drop.publishedHoming=homing;drop.publishedSocket=drop.pressSocket;drop.publishedFloor=drop.floor
 drop.publishedDronePull=dronePull
 part:SetAttribute('SnapshotAt',now)
end
local function pendingOre(p)
 local units,nodes=0,{}
 for _,drop in pairs(pickups) do
  if drop.owner==p.player.UserId and drop.runId==data(p).run.id then units+=drop.units;nodes[drop.nodeId]=true end
 end
 local count=0;for _ in pairs(nodes) do count+=1 end
 return units,count
end
local function award(d: any,r: any,specialistCut: boolean?,extraction: boolean?)
 local p=profiles[d.owner];if not healthy(p) or not playerCanMine(p,r.field) or (r.kind=='Geode' and not r.manualOpened) then return end
 if r.gemReward and not r.manualOpened then return end
 local profile=data(p);local material=r.field.cfg.Material or r.field.cfg.Key or r.field.cfg.Name
 if r.field.cfg.SelectionOnly and Workshop.CRYSTAL_BY_MATERIAL[material] then
  if r.cargoProduced then return end
  local early=d.stats.earlyDrop or 0
  if extraction and (not DroneRoles.isWorker(d.role) or not Mining.looseSeamsReady(r.hp,r.maxHP,early)) then return end
  local tier=Workshop.CRYSTAL_BY_MATERIAL[material]
  local specialist=specialistCut and DroneCatalog.Types[d.role]
  local amount=r.ore*(specialist and specialist.Yield or 1)*d.stats.yieldMultiplier*tier.value+(profile.run.yieldRemainders[material] or 0)
  local crystal=r.gemReward
  if crystal==nil then crystal=math.random()<Workshop.CRYSTAL_CHANCE end
  local mass=math.max(1,math.floor(amount/tier.value+.5))
  local dust=math.min(1000000,mass*(crystal and 100 or Workshop.PITY_PERCENT))
  local stoneUnits=crystal and 0 or math.min(1000000,mass*100)
  local lucky=not r.gemReward and Mining.luckyMultiplier(math.random()) or 1
  local value=math.clamp(math.floor(amount*(crystal and 8 or .3)*lucky),1,1000000)
  profile.run.yieldRemainders[material]=amount-math.floor(amount)
  r.cargoProduced=true;r.extractedOre=r.ore;r.part:SetAttribute('CargoReward',crystal and 'Gem' or 'Stone');r.part:SetAttribute('ExtractedOre',r.ore)
  local fieldTop=r.field.part.Position.Y+r.field.part.Size.Y*.5
  local vx,vy,vz=OreDrops.cargoLaunch(pickupSerial+1,false)
  local out=Vector3.new(vx,0,vz).Unit
  -- The reward emerges from the split. Early extraction still clears a living rock.
  local edge=extraction and Vector3.new(r.part.Size.X,0,r.part.Size.Z).Magnitude*.5+.42 or .24
  local position=r.part.Position+out*edge+Vector3.yAxis*(r.part.Size.Y*.18+.18)
  local cut=not crystal and (r.part:GetAttribute('CrystalCut') or 'Original') or 'Original'
  local cargo=Workshop.saleCargo(material,value,not crystal,dust,stoneUnits,r.modifiers or 0,cut)
  scene.spawnOrePickup(r.part,{owner=d.owner,runId=profile.run.id,nodeId=r.id,
   material=cargo,tierMaterial=material,value=Workshop.saleItem(cargo).cash,
   stone=not crystal,rareGem=crystal,units=1,raw=true,oreArc=true,finishing=not extraction,
   floor=fieldTop+.22,fieldPart=r.field.part,reachBonus=early*14,modifiers=r.modifiers,lucky=lucky>1 and lucky or nil},
   position,Vector3.new(vx,vy,vz),r.field.color)
  p.dirty=true;p.publishDirty=true;return
 end
 local target=extraction and Mining.extractedOre(r.ore,r.stage,r.stageCount,d.stats.earlyDrop) or r.ore
 local reachBonus=extraction and (d.stats.earlyDrop or 0)*56 or 0
 local base=math.max(0,target-(r.extractedOre or 0));if base==0 then return end
 local special=not extraction and specialistCut and d.specialJob and d.specialJob.targetId==r.id and DroneCatalog.Types[d.role]
 -- Keep the existing whole-rock specialist bonus on the final collapse.
 -- Partial extraction advances one shared ledger, independent of worker.
 local bonus=special and r.ore*((special.Yield or 1)-1) or 0
 local amount=(base+bonus)*d.stats.yieldMultiplier*discoveries:Multiplier(p.player,'Yield')+(profile.run.yieldRemainders[material] or 0)
 local units=math.floor(amount);profile.run.yieldRemainders[material]=amount-units
 r.extractedOre=target;r.part:SetAttribute('ExtractedOre',target)
 if d.deployedCarrier and logistics then
  local accepted=logistics:deposit(p,material,units)
  local pending=profile.run.logistics.pendingCargo
  if accepted<units then pending[material]=(pending[material] or 0)+units-accepted end
  p.dirty=true;p.publishDirty=true;return
 end
 if units<=0 then p.dirty=true;return end
 local fieldTop=r.field.part.Position.Y+r.field.part.Size.Y*.5
 local ground=r.referenceCrystal and fieldTop or (r.part:GetAttribute('GroundY') or fieldTop)
 local _,nodes=pendingOre(p)
 local nodeDrops=0
 for _,drop in pairs(pickups) do
  if drop.owner==d.owner and drop.runId==profile.run.id and drop.nodeId==r.id and not drop.compacted
   and not scene.oreExpired(drop,now) then nodeDrops+=1 end
 end
 if nodes>=OreDrops.MAX_NODES or nodeDrops>=4 then
  -- Consolidate overflow at a nearby pile of the same ore. Renew the pile's
  -- lifetime without restarting the existing fragment's motion or spin.
  local nearest,nearestId,distance=nil,nil,math.huge
  for id,drop in pairs(pickups) do
   if drop.owner==d.owner and drop.runId==profile.run.id and drop.material==material and not drop.compacted
    and (nodeDrops<4 or drop.nodeId==r.id) and not scene.oreExpired(drop,now) then
    local delta=Vector3.new(drop.x,drop.y,drop.z)-r.position
    local dist=delta:Dot(delta)
    if not nearest or dist<distance or dist==distance and id<nearestId then
     nearest,nearestId,distance=drop,id,dist
    end
   end
  end
  if nearest then
   nearest.units+=units;nearest.refreshedAt=now
   if r.modifiers then
    nearest.modifiers=bit32.bor(nearest.modifiers or 0,r.modifiers)
    nearest.part:SetAttribute('RockModifiers',nearest.modifiers)
   end
   nearest.reachBonus=math.max(nearest.reachBonus or 0,reachBonus)
   nearest.part:SetAttribute('Units',nearest.units)
   nearest.part:SetAttribute('ExpiresAt',(nearest.modifiers or 0)==0 and now+OreDrops.LIFETIME or nil)
   p.dirty=true;p.publishDirty=true;return
  end
 end
 local limit=4-nodeDrops
 if r.field.cfg.SelectionOnly then limit=math.min(limit,math.max(1,math.floor(units/Workshop.COMPACTOR_BATCH))) end
 for index,n in ipairs(OreDrops.partition(units,limit)) do
  local ox,oy,oz,vx,vy,vz=OreDrops.launch(index,pickupSerial+1,r.part.Size.X,r.part.Size.Y,r.part.Size.Z)
  local position=r.part.Position+Vector3.new(ox,oy,oz)
  scene.spawnOrePickup(r.part,{owner=d.owner,runId=profile.run.id,nodeId=r.id,material=material,units=n,quiet=r.referenceCrystal,
   oreArc=true,floor=ground+.22,fieldPart=r.field.part,reachBonus=reachBonus,modifiers=r.modifiers},position,Vector3.new(vx,vy,vz),r.field.color)
 end
 p.dirty=true;p.publishDirty=true
end
function scene.pressSocket(position,yaw,slot)
 return (CFrame.new(position)*CFrame.Angles(0,yaw,0)):PointToWorldSpace(RoleConfig.PressSockets[slot])
end
function scene.resetPress(press,restore)
 local job=press.pressJob
 if not job then return end
 for slot,id in ipairs(job.ids) do
  local drop=pickups[id]
  if drop and drop.pressCarrier==press then
   drop.pressCarrier=nil;drop.pressSocket=nil;drop.pressMarked=nil;drop.homing=false;drop.dronePull=false
   drop.pressBlockedUntil=now+1
   if restore and drop.part.Parent then
    local origin=job.origins[slot]
    drop.x,drop.y,drop.z=origin.X,origin.Y,origin.Z
    drop.vx,drop.vy,drop.vz=0,0,0
    drop.part:SetAttribute('PressSocket',nil);drop.part:SetAttribute('PressMarked',nil)
    drop.part:SetAttribute('PressCastAt',nil);drop.part:SetAttribute('PressDrone',nil)
    drop.part:SetAttribute('PressSlot',nil);drop.part:SetAttribute('PressOrigin',nil)
    scene.snapshotOrePickup(drop)
   end
  end
 end
 if restore and job.castAt then press.model:SetAttribute('PressGripAt',nil) end
 press.pressJob=nil
end
function scene.finishPress(press,drops)
 local job=press.pressJob
 local first,second=drops[1],drops[2]
 local value=first.value+second.value
 local output={owner=first.owner,runId=first.runId,nodeId=first.nodeId,tierMaterial=first.tierMaterial,
  material=Workshop.cargoKey(first.tierMaterial,value),stone=first.stone,compactorOutput=true,value=value,units=1,raw=true,oreArc=true,
  floor=job.floor,fieldPart=first.fieldPart,modifiers=job.modifiers}
 local a,b=Workshop.saleItem(first.material),Workshop.saleItem(second.material)
 if a and b then
  local cashBonus,dustBonus=a.cashBonus+b.cashBonus,a.dustBonus+b.dustBonus
  output.material=Workshop.saleCargo(first.tierMaterial,value-cashBonus,first.stone,a.dust+b.dust-dustBonus,
   a.stoneUnits+b.stoneUnits,job.modifiers,a.cut or 'Original',cashBonus,dustBonus,bit32.bor(a.bonusMask,b.bonusMask))
 end
 local from=job.position+job.direction*1.5-Vector3.yAxis*1.25
 local velocity=job.direction*7.3+Vector3.yAxis*29
 scene.spawnOrePickup(first.part,output,from,velocity,first.part.Color)
 for _,id in ipairs(job.ids) do
  local drop=pickups[id]
  drop.part:SetAttribute('ProcessedPosition',job.position-Vector3.yAxis*1.3);drop.part:SetAttribute('ProcessedAt',now)
  drop.part.Transparency=1;Debris:AddItem(drop.part,Workshop.PRESS_CONTACT+.22);pickups[id]=nil
 end
 press.pressUntil=now+Workshop.PRESS_RECOVER
 press.model:SetAttribute('PressEjectPosition',from)
 press.model:SetAttribute('PressEjectDirection',job.direction)
 press.model:SetAttribute('PressEjectAt',now)
 scene.resetPress(press,false)
end
function scene.cargoInSquare(square,position)
 local reach=square.half+8
 return math.abs(position.X-square.center.X)<=reach and math.abs(position.Z-square.center.Z)<=reach
end
function scene.pressClearing(press,square,first,second,character)
 local a,b=first.position,second.position
 local middle=(a+b)*.5
 local across=Vector3.new(b.X-a.X,0,b.Z-a.Z)
 local axis=across.Magnitude>.02 and across.Unit or Vector3.zAxis
 local side=Vector3.yAxis:Cross(axis)
 if side:Dot(press.pos-middle)<0 then side=-side end
 local bed=square.field.part
 local floor=bed.Position.Y+bed.Size.Y*.5+.22
 local ignore={pickupFolder,droneFolder,character}
 local outputRadius=Mining.ORE_SIZE_SCALE[first.tier+1]
 -- Approach from the nearby side first. Diagonals and the center let the
 -- grapples work between clumps and when the pin sits near a bed edge.
 local offsets={side*4,-side*4,side*7,-side*7,
  side*5+axis*4,side*5-axis*4,-side*5+axis*4,-side*5-axis*4,Vector3.zero}
 for _,offset in ipairs(offsets) do
  local height=math.max(floor,a.Y,b.Y)+6.4
  local position=Vector3.new(middle.X,height,middle.Z)+offset
  local direction=offset.Magnitude>0 and offset.Unit or side
  local yaw=Feel.levelYaw(position,position+direction,press.yaw)
  if scene.outsidePickupBed(bed,position) or not los(press.pos,position,nil,ignore,true)
   or not los(position,position-Vector3.yAxis*3.5,nil,ignore,true)
   or not los(a,scene.pressSocket(position,yaw,1),nil,ignore,true)
   or not los(b,scene.pressSocket(position,yaw,2),nil,ignore,true) then continue end
  -- At the field edge, try ejecting back toward the bed as well.
  for _,out in ipairs({direction,-direction,axis,-axis}) do
   local launch=position+out*1.5-Vector3.yAxis*1.25
   local arc=OreDrops.rawArc(launch.X,launch.Y,launch.Z,out.X*7.3,29,out.Z*7.3,floor)
   local landing=Vector3.new(arc.landX,floor,arc.landZ)
   if scene.outsidePickupBed(bed,landing) then continue end
   local x,y,z=OreDrops.rawPose(arc,29/OreDrops.GEM_GRAVITY)
   local apex=Vector3.new(x,y,z)
   if not los(launch,apex,nil,ignore,true) or not los(apex,landing,nil,ignore,true) then continue end
   local clear=true
   for _,edge in ipairs({Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis}) do
    local corner=landing+edge*outputRadius
    if scene.outsidePickupBed(bed,corner) or not los(corner+Vector3.yAxis*4,corner,nil,ignore,true) then clear=false;break end
   end
   if clear then return position,yaw,out,floor end
  end
 end
end
function scene.pressCandidate(square,drop,position)
 return drop.raw and not drop.compacted and Mining.sizeTier(drop.modifiers)<4 and drop.fieldPart==square.field.part
  and scene.cargoInSquare(square,position)
end
function scene.pressHasPower(press)
 return not scene.chargingStation or press.battery+1e-6>=Workshop.PRESS_POWER_COST
end
function scene.pressPairingWindow(p,drop,position)
 local press=p.compactor
 local square=p.miningSquare
 if not press or press.hp<=0 or press.carrierId or not square or not scene.pressCandidate(square,drop,position) then return false end
 -- Hold Big and Massive ore for the next matching input while this pin is active.
 -- Plain ore gets a short chance to pair and can then move on to the Emptiers.
 if Mining.sizeTier(drop.modifiers)>1 then return true end
 return not press.recharging and scene.pressHasPower(press) and not press.pressJob and now>=(drop.pressBlockedUntil or 0)
  and drop.age-(drop.firstLandedAge or 0)<Workshop.COMPACTOR_PAIR_WINDOW
end
function scene.planPress(p,press,candidates)
 press.pressWaiting=not press.pressJob and #candidates>0
 table.sort(candidates,function(a,b)
  if a.tier~=b.tier then return a.tier>b.tier end
  if a.distance~=b.distance then return a.distance<b.distance end
  return a.id<b.id
 end)
 local probes=0
 for i,a in ipairs(candidates) do
  for j=i+1,#candidates do
   local b=candidates[j]
   if b.tier~=a.tier then break end
   if a.drop.tierMaterial~=b.drop.tierMaterial or (a.drop.stone==true)~=(b.drop.stone==true) or a.drop.value+b.drop.value>1000000
    or (a.position-b.position).Magnitude>Workshop.COMPACTOR_REACH then continue end
   local itemA,itemB=Workshop.saleItem(a.drop.material),Workshop.saleItem(b.drop.material)
   if itemA and itemB and (itemA.dust+itemB.dust>1000000 or itemA.stoneUnits+itemB.stoneUnits>1000000) then continue end
   probes+=1
   if probes>24 then return end
   local position,yaw,direction,floor=scene.pressClearing(press,p.miningSquare,a,b,p.player.Character)
   if position then
    -- A better pair can take over any claim before the visible cast begins.
    scene.resetPress(press,true)
    press.pressJob={ids={a.id,b.id},origins={a.position,b.position},square=p.miningSquare,
     position=position,yaw=yaw,direction=direction,floor=floor,
     arriveBy=math.max(now,press.thinkUntil or 0)+Workshop.COMPACTOR_ARRIVAL_TIME,
     tier=a.tier,modifiers=Mining.nextSizeMask(a.drop.modifiers,b.drop.modifiers)}
    press.pressWaiting=false
    for _,candidate in ipairs({a,b}) do
     local drop=candidate.drop
     drop.pressCarrier=press
     if (drop.modifiers or 0)==0 then
      local untilTime=press.pressJob.arriveBy+Workshop.GRAPPLE_MARK+Workshop.GRAPPLE_CAST+Workshop.GRAPPLE_REEL
       +(p.pressDuration or Workshop.PRESS_DURATION)+1
      drop.returnUntil=math.max(untilTime,drop.returnUntil or 0)
      drop.part:SetAttribute('ExpiresAt',OreDrops.deadline(drop.spawnAt,drop.returnUntil))
     end
     local courier=drop.courier
     if courier then courier.orePickupId=nil;courier.oreDock=nil;courier.pickupAt=nil;drop.courier=nil end
    end
    return
   end
  end
 end
end
function scene.stepPress(p,press)
 local job=press.pressJob
 local drops={pickups[job.ids[1]],pickups[job.ids[2]]}
 if press.hp<=0 or press.carrierId or not characterRoot(p) or (p.miningSquare~=job.square and not job.startedAt)
  or (not job.castAt and now>job.arriveBy) then scene.resetPress(press,true);return end
 for slot=1,2 do
  local drop=drops[slot]
  if not drop or not drop.part.Parent or drop.runId~=data(p).run.id or scene.oreExpired(drop,now) then
   scene.resetPress(press,true);return
  end
 end
 if not healthy(p) then
  -- Keep the earned inputs if a save pauses flight or work.
  scene.resetPress(press,true);return
 end
 if not job.startedAt and not scene.pressHasPower(press) then
  scene.resetPress(press,true);return
 end
 if not job.castAt then
  if now<(press.thinkUntil or 0) or (press.pos-job.position).Magnitude>.8 then return end
  local ignore={pickupFolder,droneFolder,p.player.Character}
  for slot=1,2 do
   if not los(job.origins[slot],scene.pressSocket(job.position,job.yaw,slot),nil,ignore,true) then
    scene.resetPress(press,true);return
   end
  end
  press.pos=job.position;press.yaw=job.yaw;job.castAt=now+Workshop.GRAPPLE_MARK
  for slot,drop in ipairs(drops) do
   drop.pressMarked=true
   drop.part:SetAttribute('PressMarked',true);drop.part:SetAttribute('PressDrone',press.id)
   drop.part:SetAttribute('PressSlot',slot);drop.part:SetAttribute('PressOrigin',job.origins[slot])
   drop.part:SetAttribute('PressCastAt',job.castAt)
  end
  press.model:SetAttribute('PressGripAt',job.castAt+Workshop.GRAPPLE_CAST)
 end
 if job.startedAt then
  if scene.chargingStation then
   local progress=math.clamp((now-job.startedAt)/(job.finishAt-job.startedAt),0,1)
   local spent=Workshop.PRESS_POWER_COST*progress
   press.battery=math.max(0,press.battery-(spent-(job.powerSpent or 0)))
   job.powerSpent=spent
  end
  if now>=job.finishAt then scene.finishPress(press,drops) end
  return
 end
 local t=math.clamp((now-job.castAt-Workshop.GRAPPLE_CAST)/Workshop.GRAPPLE_REEL,0,1)
 if t<=0 then return end
 for slot,drop in ipairs(drops) do
  local target=scene.pressSocket(job.position,job.yaw,slot)
  local position=Workshop.grapplePull(job.origins[slot],target,t)
  drop.x,drop.y,drop.z=position.X,position.Y,position.Z
  drop.vx,drop.vy,drop.vz=0,0,0;drop.homing=t<1;drop.dronePull=t<1
  if t>=1 then
   drop.pressSocket=slot;drop.pressMarked=nil
   drop.part:SetAttribute('PressSocket',slot);drop.part:SetAttribute('PressMarked',nil)
   -- Keep the cast receipt for clients playing the buffered motion or joining mid-reel.
  end
  if now>=(drop.snapshotAt or 0) or t>=1 then scene.snapshotOrePickup(drop) end
 end
 if t>=1 then
  job.startedAt=now;job.finishAt=now+(p.pressDuration or Workshop.PRESS_DURATION)
  press.model:SetAttribute('PressAt',now)
 end
end
function scene.orePullClear(drop,from,target,targetModel)
 if drop.pullTarget~=targetModel or now>=(drop.queryAt or 0)
  or (from-drop.pullFrom).Magnitude>1.25 or (target-drop.pullTo).Magnitude>1.25 then
  drop.clearPath=los(from,target,targetModel,{pickupFolder,droneFolder},true,true)
  drop.queryAt=now+.15;drop.pullTarget=targetModel;drop.pullFrom=from;drop.pullTo=target
 end
 return drop.clearPath==true
end
function scene.vacuumApproach(drop,from,hr)
 if drop.vacuumRouteRoot~=hr or now>=(drop.vacuumRouteAt or 0) then
  drop.vacuumRouteAt=now+.2;drop.vacuumRouteRoot=hr;drop.vacuumGoal=nil
  local ignore={pickupFolder,droneFolder}
  -- The raised intake can clear a bank while staying inside the pull radius.
  for _,height in ipairs({3.2,8}) do
   local goal=Vector3.new(from.X,drop.floor+height,from.Z)
   local intake=goal-Vector3.yAxis*.7
   if (intake-from).Magnitude<=13 and los(intake,hr.Position,hr.Parent,ignore) and los(from,intake,nil,ignore) then
    drop.vacuumGoal=goal;break
   end
  end
 end
 return drop.vacuumGoal
end
function scene.playerCanPickOre(p,drop,id,hr,from,reach)
 local job=drop.pressCarrier and drop.pressCarrier.pressJob
 -- (Owner, Nov 24: "no more picking up gems by walking through them". A dig
 -- gem is never walked up or prompted; the vacuum takes it: scene.vacuumGem.)
 return drop.raw and not drop.digTier and drop.owner==p.player.UserId and drop.runId==data(p).run.id
  and drop.part.Parent and drop.units>0 and not (job and job.castAt)
  and not (drop.homing and drop.dronePull) and OreDrops.collectible(drop)
  and now>=(drop.launchAt or 0) and not scene.oreExpired(drop,now)
  and (hr.Position-from).Magnitude<=reach and scene.orePullClear(drop,from,hr.Position,hr.Parent)
end
function scene.requestOrePickup(p,id)
 if not R.finite(id) or id%1~=0 then return end
 local drop=pickups[id]
 local hr=characterRoot(p)
 if not drop or not hr
  or Pro.cargoUnits(data(p))>=scene.bagCapacity(p) then return end
 local from=Vector3.new(drop.x,drop.y,drop.z)
 local reach=(p.cargoReach or OreDrops.CARGO_REACH)+(drop.reachBonus or 0)*Workshop.ORE_REACH_SCALE
 drop.queryAt=0
 if not scene.playerCanPickOre(p,drop,id,hr,from,reach) then return end
 if drop.pressCarrier then scene.resetPress(drop.pressCarrier,true) end
 drop.playerPickup=true
 p.player:SetAttribute('MA_OrePickup',nil)
 local courier=drop.courier
 if courier and courier.orePickupId==id then
  courier.orePickupId=nil;courier.oreDock=nil;courier.oreYaw=nil;courier.pickupAt=nil
  drop.part:SetAttribute('CourierDocking',nil)
 end
 drop.courier=nil
end
function scene.offerOrePickup(p,id,distance)
 if distance<p.orePromptDistance or distance==p.orePromptDistance and id<p.orePromptId then
  p.orePromptId=id;p.orePromptDistance=distance
 end
end
-- Credits a loose ore drop to its owner's bag (walked up, or vacuumed).
-- quiet: the client plays its own arrival (the vacuum's gem pop).
-- roomy: it goes straight over a sell counter (a towed gem), so it needs no
-- room in the bag.
function scene.creditOreDrop(p,drop,id,target,quiet,roomy)
 -- A dig gem caught inside the streak window is worth its multiple.
 local material,streak,mult=drop.material,nil,1
 if drop.digTier then
  streak=scene.digStreakNext(p);mult=Config.DigCube.streakMult(streak)
  local marks=scene.weatherMarks(drop.modifiers)
  if mult>1 or marks>0 then material=scene.digGemCargo(drop.digTier,drop.digVolume,mult,marks,drop.digRoll) or material end
 end
 local accepted=Pro.addCargo(data(p),material,drop.units,roomy and 1e9 or scene.bagCapacity(p))
 if accepted>0 then
  if streak then scene.digStreakSet(p,streak) end
  if drop.digTier and p.digPlot then p.digHaul=(p.digHaul or 0)+Workshop.saleItem(material).cash*accepted end
  drop.units-=accepted;p.dirty=true;p.publishDirty=true
  p.collectSerial=(p.collectSerial or 0)+1
  p.collectTotal=(p.collectTotal or 0)+accepted
  p.player:SetAttribute('CollectedOreTotal',p.collectTotal)
  local color=drop.part.Color
  p.player:SetAttribute('MA_Collect',Http:JSONEncode({serial=p.collectSerial,total=p.collectTotal,at=now,units=accepted,pickupId=id,exhausted=drop.units==0,quiet=quiet or drop.quiet,physical=drop.raw==true,mult=mult,streak=streak,streakFor=streak and Config.DigCube.STREAK_WINDOW or nil,x=drop.x,y=drop.y,z=drop.z,
   wx=drop.digTier and scene.weatherMarks(drop.modifiers) or nil,
   r=math.floor(color.R*255),g=math.floor(color.G*255),b=math.floor(color.B*255)}))
  if drop.units==0 then
   if quiet then drop.part:SetAttribute('VacuumCollected',true) end
   drop.part:SetAttribute('Units',0);drop.part:SetAttribute('CollectedPosition',target);drop.part:SetAttribute('CollectedAt',now)
   drop.part.Transparency=1;Debris:AddItem(drop.part,.35);pickups[id]=nil
  else drop.part:SetAttribute('Units',drop.units);drop.clearPath=false;drop.queryAt=0 end
 end
 return accepted
end
-- A dig gem reached your hand on the tether (client GemTether, at the catch;
-- the action keeps its old name, from when the vacuum swallowed gems): it is
-- credited if it is yours, still there, and near you. (60: the tether's 40
-- studs, the gem falling into the pit on the client, and walking while it
-- reels in.)
local VACUUM_GEM_REACH=60
function scene.vacuumGem(p,payload)
 local id=type(payload)=='table' and payload.id
 if not R.finite(id) or id%1~=0 then return end
 local drop=pickups[id]
 local hr=characterRoot(p)
 if not drop or not hr or not healthy(p) or not drop.digTier or not scene.digActive(p) then return end
 if not (drop.raw and drop.owner==p.player.UserId and drop.runId==data(p).run.id and drop.part.Parent and drop.units>0 and not scene.oreExpired(drop,now)) then return end
 if (hr.Position-Vector3.new(drop.x,drop.y,drop.z)).Magnitude>VACUUM_GEM_REACH then return end
 if Pro.cargoUnits(data(p))>=scene.bagCapacity(p) then return end
 scene.creditOreDrop(p,drop,id,hr.Position,true)
end
local function pickupStep(dt)
 local activePresses={}
 local updatePrompt=now>=(scene.orePromptAt or 0)
 if updatePrompt then scene.orePromptAt=now+.10 end
 for _,p in pairs(profiles) do
  p.pinOreOutOfReach=nil
  if updatePrompt then p.orePromptId=nil;p.orePromptDistance=math.huge end
  if p.vacuum then
   p.previousVacuumTargetId=p.vacuumTarget and p.vacuumTarget.id
   p.vacuumTarget=nil;p.vacuumScore=math.huge
  end
  local press=p.compactor
  if not press then continue end
  if not p.miningSquare or press.hp<=0 or press.carrierId or press.recharging or not scene.pressHasPower(press)
   or not healthy(p) or not characterRoot(p) then
   press.pressWaiting=false
  elseif not (press.pressJob and (press.pressJob.castAt or press.pressJob.tier>=3))
   and now>=math.max(press.pressUntil or 0,press.pressSearchAt or 0) then
   -- Reserve the best available pair while the spinner is still visible.
   press.pressSearchAt=now+.18
   activePresses[press.owner]={}
  end
 end
 if next(activePresses) then
  for id,drop in pairs(pickups) do
   local candidates=activePresses[drop.owner]
   local p=candidates and profiles[drop.owner]
   if not p or drop.pressCarrier or drop.playerPickup or drop.homing
    or not OreDrops.collectible(drop) or not drop.part.Parent or now<(drop.launchAt or 0)
    or now<(drop.pressBlockedUntil or 0) or scene.oreExpired(drop,now)
    or now<(drop.relayUntil or 0) or (drop.courier and drop.courier.oreDock)
    or drop.runId~=data(p).run.id then continue end
   local position=Vector3.new(drop.x,drop.y,drop.z)
   local tier=Mining.sizeTier(drop.modifiers)
   if scene.pressCandidate(p.miningSquare,drop,position) and (not p.compactor.pressJob or tier>p.compactor.pressJob.tier) then
    local offset=p.compactor.pos-position
    table.insert(candidates,{id=id,drop=drop,tier=tier,position=position,
     distance=offset.X^2+offset.Z^2})
   end
  end
  for owner,candidates in pairs(activePresses) do
   local p=profiles[owner];scene.planPress(p,p.compactor,candidates)
  end
 end
 for _,p in pairs(profiles) do
  local press=p.compactor
  if press and press.pressJob then scene.stepPress(p,press) end
 end
 for id,drop in pairs(pickups) do
  local p=profiles[drop.owner]
  if p and drop.pressCarrier and drop.pressCarrier~=p.compactor then scene.resetPress(drop.pressCarrier,true) end
  if not p or p.leaving or data(p).run.id~=drop.runId or scene.oreExpired(drop,now) then
   drop.part:Destroy();pickups[id]=nil;if p then p.publishDirty=true end
  elseif healthy(p) and drop.pressCarrier then
   if updatePrompt then
    local hr=characterRoot(p)
    local from=Vector3.new(drop.x,drop.y,drop.z)
    local reach=(p.cargoReach or OreDrops.CARGO_REACH)+(drop.reachBonus or 0)*Workshop.ORE_REACH_SCALE
    if hr and Pro.cargoUnits(data(p))<scene.bagCapacity(p)
     and scene.playerCanPickOre(p,drop,id,hr,from,reach) then
     scene.offerOrePickup(p,id,(hr.Position-from).Magnitude)
    end
   end
  elseif healthy(p) and now>=(drop.launchAt or 0) then
   -- A chip can roll off a raised ore bed. Sample the real map floor only
   -- outside its original footprint, at bounded intervals while moving.
   if drop.fieldPart and (not drop.arc or drop.arcEnded) and now>=(drop.floorQueryAt or 0) then
    local position=Vector3.new(drop.x,drop.y,drop.z)
    local outside=scene.outsidePickupBed(drop.fieldPart,position)
    drop.floorQueryAt=now+.25
    if outside and (not drop.floorQueryX or (drop.x-drop.floorQueryX)^2+(drop.z-drop.floorQueryZ)^2>.25) then
     local floor=scene.pickupFloorBelow(position)
     if floor then drop.floor=floor;drop.part:SetAttribute('FloorY',floor) end
     drop.floorQueryX=drop.x;drop.floorQueryZ=drop.z
    end
   end
   local from=Vector3.new(drop.x,drop.y,drop.z)
   local hr=characterRoot(p);local target=hr and hr.Position or from
   local naturalReach=(drop.raw and (p.cargoReach or OreDrops.CARGO_REACH) or p.magnetRange)+(drop.reachBonus or 0)*Workshop.ORE_REACH_SCALE
   local hasSpace=hr~=nil and Pro.cargoUnits(data(p))<scene.bagCapacity(p)
   -- Protect an earned drop during a real depot visit, including buying a
   -- pack with a partially full bag. The same 180-second cap still applies.
   local depotVisit=false
   if drop.raw and drop.landed and hr and p.miningSquare and scene.runStart and scene.packStation then
    if now>=(p.pickupVisitCheckAt or 0) or p.pickupVisitSquare~=p.miningSquare then
     local floor=scene.depotFloor
     p.pickupVisitCheckAt=now+1;p.pickupVisitSquare=p.miningSquare
     p.pickupDepotVisit=(hr.Position-p.miningSquare.center).Magnitude>28
      and Mining.onSelectorDepotRoute(hr.Position,p.miningSquare.center,scene.packStation.Position,floor and floor.CFrame,floor and floor.Size)
    end
    depotVisit=p.pickupDepotVisit
   end
   if drop.raw and drop.landed and hr and (not hasSpace or depotVisit) and now>=(drop.returnCheckAt or 0) then
    drop.returnCheckAt=now+1
    local counter=scene.packStation.Position
    local walkingDistance=(target-counter).Magnitude+(from-counter).Magnitude
    local deadline=OreDrops.sellTripDeadline(drop.spawnAt,now,walkingDistance,drop.returnUntil)
    if deadline then
     drop.returnUntil=deadline
     drop.part:SetAttribute('ExpiresAt',deadline)
    end
   end
   local vacuum=Workshop.VACUUM_ENABLED and p.vacuum or nil
   local courier=drop.courier
   local docking=courier and courier.orePickupId==id and courier.oreDock~=nil and courier.hp>0
   local dockingId=docking and courier.id or nil
   if drop.part:GetAttribute('CourierDocking')~=dockingId then drop.part:SetAttribute('CourierDocking',dockingId) end
   local relay=Workshop.VACUUM_ENABLED and now<(drop.relayUntil or 0)
   local vacuuming=false
   local vacuumApproaching=false
   local relayReach=p.vacuumReach+12
   local reach=relay and math.max(relayReach,naturalReach) or naturalReach
   local withinReach=hasSpace and (drop.playerPickup or updatePrompt) and scene.playerCanPickOre(p,drop,id,hr,from,naturalReach)
   if updatePrompt and drop.part:GetAttribute('ManualPickupReady')~=(withinReach==true) then drop.part:SetAttribute('ManualPickupReady',withinReach==true) end
   local playerPull=drop.playerPickup and withinReach
   if drop.playerPickup and not playerPull then drop.playerPickup=nil end
   if updatePrompt and withinReach and not playerPull and not drop.pressCarrier and not scene.pressPairingWindow(p,drop,from) then
    -- Simulator-style magnet: anything you walk near flies into the bag.
    scene.requestOrePickup(p,id)
    playerPull=drop.playerPickup==true
   end
   if playerPull then
    reach=naturalReach
   elseif hasSpace and vacuum and vacuum.hp>0 and not vacuum.carrierId and not relay
    and not scene.pressPairingWindow(p,drop,from)
    and not (drop.courier and drop.courier.orePickupId==id and drop.courier.hp>0 and drop.courier.model.Parent)
    and drop.landed and drop.age>=OreDrops.SCATTER_TIME then
    local distance=(target-from).Magnitude
    local committed=id==p.previousVacuumTargetId
    local searchReach=committed and relayReach or p.vacuumReach
    local goal=distance<=searchReach and (distance>naturalReach or not scene.orePullClear(drop,from,target,hr.Parent)) and scene.vacuumApproach(drop,from,hr)
    if goal then
     local intake=vacuum.pos-Vector3.new(0,.7,0)
     local gap=(intake-from).Magnitude
     local score=committed and -1 or gap
     if score<p.vacuumScore or (score==p.vacuumScore and id<p.vacuumTarget.id) then
      p.vacuumScore=score;p.vacuumTarget={position=goal,id=id}
     end
     if gap<=13 then target=intake;reach=13;vacuuming=true
     else vacuumApproaching=true end
    end
   end
   local canCollect=not docking and (vacuuming or hasSpace and (playerPull or not drop.raw or relay))
    and (target-from).Magnitude<=reach
   local targetModel=vacuuming and vacuum.model or hr and hr.Parent
   if canCollect then
    canCollect=scene.orePullClear(drop,from,target,targetModel)
   end
   local square=p.miningSquare
   if not p.pinOreOutOfReach and square and drop.raw and drop.fieldPart==square.field.part
    and drop.landed and drop.age>=OreDrops.SCATTER_TIME and hasSpace and not canCollect
    and (target-from).Magnitude>naturalReach and not vacuumApproaching
    and scene.cargoInSquare(square,from) then
    p.pinOreOutOfReach=square
   end
   local pickupDt=drop.launchAt and math.min(dt,now-drop.launchAt) or dt
   drop.dronePull=vacuuming
   local reached,groundSpeed=OreDrops.step(drop,{x=target.X,y=target.Y,z=target.Z},pickupDt,canCollect,reach)
   if groundSpeed and groundSpeed>1 and not drop.firstImpactPublished then
    drop.firstImpactPublished=true
    drop.part:SetAttribute('GroundImpactAt',drop.arc and drop.launchAt+drop.arc.contact or now)
    drop.part:SetAttribute('GroundImpactSpeed',groundSpeed)
    drop.part:SetAttribute('GroundImpactPosition',Vector3.new(drop.arc and drop.arc.landX or drop.x,drop.floor,drop.arc and drop.arc.landZ or drop.z))
    drop.part:SetAttribute('GroundImpactSerial',1)
   end
   if reached and los(Vector3.new(drop.x,drop.y,drop.z),target,targetModel,{pickupFolder,droneFolder},true,true) then
    if vacuuming then
     local lifted=Vector3.new(drop.x,drop.y,drop.z)
     if los(lifted,hr.Position,hr.Parent,{pickupFolder,droneFolder}) then
      drop.relayUntil=now+3;drop.queryAt=0
     end
    else
    scene.creditOreDrop(p,drop,id,target)
    end
   end
   if pickups[id] and now>=(drop.snapshotAt or 0) then scene.snapshotOrePickup(drop) end
  end
 end
 if updatePrompt then
  for _,p in pairs(profiles) do
   local candidate=pickups[p.orePromptId] and p.orePromptId
   if p.player:GetAttribute('MA_OrePickup')~=candidate then p.player:SetAttribute('MA_OrePickup',candidate) end
  end
 end
end
local hitResource: any
local function secondaryMining(d: any,primary: any,amount: number,radius: number,contactKind: string?)
 if primary.field.junk then return false end -- One claimed target per salvage job.
 local assist=contactKind=='Aftershock'
 local preferOre=assist and primary.field.cfg.SelectionOnly
 local looseSeams=d.stats.earlyDrop or 0
 local candidates={}
 for _,other in ipairs(primary.field.resources) do
  if other~=primary and not other.paid and now>=other.readyAt and other.part.Parent
   and (not d.squareJob or scene.rockInSquare(d.squareJob,other)) then
   local distance=(other.position-primary.position).Magnitude
   if distance<=radius then
    local workToOre=0
    if preferOre then
     workToOre=other.cargoProduced and math.huge or math.max(0,other.hp-(other.maxHP-10)*looseSeams)
    end
    table.insert(candidates,{resource=other,distance=distance,workToOre=workToOre})
   end
  end
 end
 table.sort(candidates,function(a,b)
  if a.workToOre~=b.workToOre then return a.workToOre<b.workToOre end
  return a.distance==b.distance and a.resource.id<b.resource.id or a.distance<b.distance
 end)
 for _,candidate in ipairs(candidates) do
  local other=candidate.resource
  if sameRockType(d,other,assist) and not other.slots[d.id] then
   if not assist then other.slots[d.id]=1 end
   local accepted=hitResource(d,other,amount,true,radius,nil,contactKind)
   if not assist then other.slots[d.id]=nil;updateSlots(other) end
   -- An obstructed first candidate must not starve a reachable second one.
   if accepted then return other.id end
  end
 end
 return false
end
function scene.recordToolScar(r,point,width,depth,heat)
 r.toolScars=r.toolScars or {}
 if ToolRules.addScar(r.toolScars,point,width,depth,heat) then
  r.part:SetAttribute('ToolScars',Http:JSONEncode(r.toolScars))
 end
end
function scene.shiftReady(p)
 return (p.shiftSeconds or 0)>0 and p.shiftReadyRun==data(p).run.id
end
function scene.reclaimBattery(d,r,broken,abilityOrigin,contactKind)
 -- Violet and Emerald have extra fracture layers. Regrowth does not restore their charge.
 local deepCrystal=r.kind=='Crystal' and r.field.cfg.SelectionOnly and r.stageCount>3
 local freshCrack=deepCrystal and not broken and r.stage>(r.deepestFracture or 0)
 if freshCrack then r.deepestFracture=r.stage end
 if not (broken or freshCrack) or (abilityOrigin and not (deepCrystal and contactKind=='Breaker'))
  or d.recharging or (d.stats.reclaim or 0)<=0 then return end
 local before=d.battery
 d.battery=math.min(d.stats.batteryCapacity,before+d.stats.reclaim)
 if d.battery-before>=1 then RoleEffects.Pulse(d.pos,Color3.fromRGB(134,221,129),.4,2.4,.20) end
end
-- Resolve the full ray before any crystal shrinks or loses CanQuery.
-- The same path drives the damage and the client beam endpoints.
local function clusterEligible(d,p,rock,field)
 return rock.field==field and not rock.openReady and not rock.openingAt and not rock.paid and rock.hp>0 and not rock.clusterShot
  and rock.part.Parent and now>=rock.readyAt and rock.kind~='Geode'
  and (not d.squareJob or scene.rockInSquare(d.squareJob,rock))
  and playerCanMine(p,rock.field) and sameRockType(d,rock,d.squareJob~=nil and d.target==rock and rock.slots[d.id]~=nil)
end
function scene.prismTrace(d,primary,station,stopAtPrimary)
 local p=profiles[d.owner]
 if not healthy(p) then return nil end
 local spec=DroneCatalog.Types.Ramiel
 local scale=RoleConfig.Prominent.Ramiel
 local aim=primary.part.CFrame:PointToWorldSpace(Vector3.yAxis*primary.part.Size.Y*.24)
 local flat=Vector3.new(aim.X-station.X,0,aim.Z-station.Z)
 local origin=station+Vector3.yAxis*scale.lift
 if flat.Magnitude>.01 then origin+=flat.Unit*(scale.span*.06) end
 local direction=(aim-origin).Unit*spec.BeamRange
 local endpoint=origin+direction
 local ignored={droneFolder,pickupFolder,p.player.Character}
 local query=RaycastParams.new();query.FilterType=Enum.RaycastFilterType.Exclude
 local hits,selected,groundNormal={},nil,nil
 for _=1,12 do
  query.FilterDescendantsInstances=ignored
  local hit=workspace:Raycast(origin,direction,query)
  if not hit then break end
  local part=hit.Instance
  local rock=resources[part:GetAttribute('ResourceId') or '']
  if rock and rock.part==part then
   if #hits>=spec.BeamTargets or not clusterEligible(d,p,rock,primary.field) then
    endpoint=hit.Position;break
   end
   local item={rock=rock,point=hit.Position,normal=hit.Normal}
   table.insert(hits,item)
   if rock==primary then
    selected=item
    if stopAtPrimary then return {origin=origin,endpoint=endpoint,hits=hits,selected=selected} end
   end
  elseif part==workspace.Terrain or not part:IsA('BasePart') or part.CanCollide then
   endpoint=hit.Position
   if hit.Normal.Y>=.55 then groundNormal=hit.Normal end
   break
  end
  table.insert(ignored,part)
 end
 return selected and {origin=origin,endpoint=endpoint,hits=hits,selected=selected,groundNormal=groundNormal} or nil
end
function scene.cutRange(d,r)
 if d.role=='Striker' and r.field.cfg.ContinuousCrystals then
  return scene.flatFields and .6 or 2.2
 end
 return 1
end
hitResource=function(d: any,r: any,amount: number,secondary: boolean?,secondaryRange: number?,abilityOrigin: any,contactKind: string?,fractureContext: any)
 local p=profiles[d.owner]
 local assist=secondary and not abilityOrigin and contactKind=='Aftershock' and r.field.cfg.SelectionOnly==true
 local clusterHit=fractureContext and fractureContext.clusterHit
 local shot=fractureContext and fractureContext.clusterShot
 local clusterRole=contactKind=='PrismFinish' and 'Ramiel' or contactKind=='NomadFinish' and 'Nomad'
 local clusterFinish=clusterRole==d.role and clusterHit and clusterHit.rock==r and shot and shot==r.clusterShot
  and shot.finishKind==contactKind and shot.drone==d and now>=shot.blastAt
 if r.clusterShot and not clusterFinish then return false end
 local square=if clusterFinish then shot.square else d.squareJob
 if square and not scene.rockInSquare(square,r) then return false end
 if not healthy(p) or d.hp<=0 or r.openReady or r.openingAt or r.geodeRejectedOwner==d.owner or r.paid or r.hp<=0 or not r.part.Parent or not R.finite(amount) or amount<=0 or (not abilityOrigin and not assist and not clusterFinish and not r.slots[d.id]) or not playerCanMine(p,r.field) or now<r.readyAt then return false end
 local shared=square~=nil and not secondary and d.target==r and r.slots[d.id]~=nil
 if contactKind~='Consumable' and contactKind~='FieldTool' and not sameRockType(d,r,assist or shared) then return false end
 local recipient=d
 local job=d.specialJob
 local special=contactKind=='Special' and DroneCatalog.Types[d.role] and r.kind~='Geode' and job and not job.impacted and job.targetId==r.id and now>=job.startedAt+job.duration*job.impact
 local shell=contactKind=='SpecialShell' and DroneCatalog.Types[d.role] and r.kind=='Geode'
 if secondary then
  for id in pairs(r.slots) do
   local worker=drones[id]
   if worker and worker~=d and worker.target==r then
    if worker.owner~=d.owner then return false end
    if recipient==d or worker.id<recipient.id then recipient=worker end
   end
  end
 end
 if not DroneRoles.isWorker(d.role) and not (abilityOrigin and DroneRoles.ability(d.role)) then return false end
 if not abilityOrigin and not DroneRoles.isMiner(d.role) and not special and not shell and not clusterFinish then return false end
 if abilityOrigin then
  local hr=characterRoot(p)
  local carrierImpact=d.deployedCarrier and contactKind=='Breaker'
  if (not carrierImpact and (not hr or not nearMiningField(hr.Position,r.field))) or not abilityLineOfSight(p,abilityOrigin,r) then return false end
  for id in pairs(r.slots) do local worker=drones[id];if not worker or worker.owner~=d.owner then return false end end
 elseif secondary then
  local primary=d.target
  -- The synchronous primary resolver alone can retain its contact through a
  -- final hit. No saved state/remote can authorize an echo from a retired node.
  if not primary or primary.field~=r.field or not primary.slots[d.id] or (primary.paid and primary.processingPrimary~=d.id) or (r.position-primary.position).Magnitude>(secondaryRange or d.stats.forkRange or 6) or (d.pos-r.position).Magnitude>d.stats.range or (d.pos-(d.workStation or scene.resourceStation(primary,d.targetSlot))).Magnitude>scene.cutRange(d,primary) or not los(d.pos,r.position,r.part,{droneFolder}) then return false end
  if assist and primary.processingPrimary~=d.id then return false end
 elseif not clusterFinish then
  local released=special and job.launched
  local station=d.workStation or scene.resourceStation(r,d.targetSlot)
  if d.target~=r or (d.pos-station).Magnitude>(released and 3 or scene.cutRange(d,r))
   or (not clusterHit and not los(released and job.from or d.pos,released and job.contact or r.position,r.part,{droneFolder})) then return false end
 end
 -- A specialist's committed job, never its caller, supplies the finite hit budget.
 if special then amount=job.damage end
 if contactKind=='Consumable' or contactKind=='FieldTool' then r.consumableWorked=true end
 local baseAmount=amount
 local discoverySpeed=discoveries:Multiplier(p.player,'Speed')
 amount=amount*discoverySpeed
 if not abilityOrigin or contactKind=='Breaker' then amount*=Mining.contactMultiplier(d.role,r.kind,r.hardness,r.stage,r.stageCount) end
 if not abilityOrigin and r.field.cfg.SelectionOnly then
  if r.hardness>=Workshop.DEEP_CUT_HARDNESS then
   amount*=d.stats.deepCutMultiplier or 1
  end
  if d.battery>d.stats.batteryCapacity*.5 then amount*=1+(d.stats.liveWire or 0) end
 end
 local shotKind=special and DroneCatalog.Types[d.role].Projectile or nil
 local shotPower=shotKind and r.field.cfg.SelectionOnly and r.hardness>=Workshop.DEEP_CUT_HARDNESS
  and DroneCatalog.projectileLayerPower(d.role,r.stage) or 1
 amount*=shotPower
 local pinnedWork=(not abilityOrigin or contactKind=='Breaker') and d.squareJob and d.squareJob==p.miningSquare
 local startShift=pinnedWork and not secondary and not clusterFinish and scene.shiftReady(p)
 if pinnedWork and (startShift or (d.squareJob==p.shiftSquare and now<(p.shiftUntil or 0))) then amount*=1.5 end
 amount=amount*(abilityOrigin and contactKind~='Breaker' and 1 or Mining.efficiency(d.role=='Charger' and 'Red' or 'Blue',r.kind))
 if (r.kind=='Geode' or r.kind=='Core') then amount=amount*(d.stats.geodeMultiplier or 1) end
 if clusterFinish then
  amount=r.hp
 elseif special then
  amount=DroneCatalog.capDamage(d.role,r.maxHP,amount)
  -- Quarter-work subtraction can leave a floating-point residue on minerals
  -- such as Ruby. Resolve only arithmetic dust, never another real chunk.
  if r.hp>amount and r.hp-amount<=math.max(1,r.maxHP)*1e-10 then amount=r.hp end
 end
 if secondary then d.forkTarget=r.position;d.forkTargetId=r.id;d.forkUntil=now+.18 end
 if secondary and not r.field.cfg.SelectionOnly then scene.hazards:beam(d.pos,r.part.Position,5,'laser') end
 if not secondary and not abilityOrigin and not clusterFinish then r.processingPrimary=d.id end
 local previous=r.stage
 local isShot=special==true or clusterFinish or contactKind=='Breaker'
 local cutStart=not secondary and not abilityOrigin and not special and d.mining and d.beamSince and d.lastCutFX~=d.beamSince
 local shapeChanged=false
 local revealed=nil
 local before=r.hp
 if r.field.cfg.ContinuousCrystals then r.gemReward=false end
 local waiting=false
 local broken=R.damage(r,amount)
 local actual=r.paid and 0 or r.hp+10
 local nextStage=if r.field.cfg.ContinuousCrystals then Feel.stage(r.hp,r.maxHP-10,r.stageCount)
  else Feel.stage(actual,r.maxHP,r.stageCount)
 local fractured=nextStage>previous and not broken
 if startShift and r.hp<before then
  p.shiftReadyRun=nil;p.shiftSquare=d.squareJob;p.shiftUntil=now+p.shiftSeconds
 end
 -- Capture the incoming surface before any fracture changes its size or facing.
 local hitSurface=clusterHit
 if not hitSurface and (shotKind or special or (r.field.cfg.SelectionOnly and (broken or fractured or isShot or cutStart))) then
  local hitFrom=shotKind and (job.from or d.pos) or d.pos
  local query=RaycastParams.new();query.FilterType=Enum.RaycastFilterType.Include;query.FilterDescendantsInstances={r.part}
  local delta=r.part.Position-hitFrom
  local direction=delta.Magnitude>.01 and delta.Unit or -Vector3.yAxis
  local hit=workspace:Raycast(hitFrom,delta,query)
  hitSurface={point=hit and hit.Position or (shotKind and job.contact) or r.part.Position-direction*r.part.Size.Y*.32,normal=hit and hit.Normal or -direction}
 end
 r.lastHitAt=now
 if r.field.cfg.SelectionOnly and (r.hardness>1 or r.steady) and d.squareJob then
  r.lastPin=d.squareJob;r.lastPinOwner=d.owner
 end
 local tool=fractureContext and fractureContext.toolKind
 if tool=='Greatsword' and not r.slice then
  r.slice=math.clamp(.5+r.part.CFrame:PointToObjectSpace(fractureContext.point).Y/r.part.Size.Y,.35,.65);r.part:SetAttribute('SliceScale',r.slice);shapeChanged=true
 end
 if tool=='Melt' or tool=='JellyGrenade' or (special and d.role=='Starforge') or (not r.referenceCrystal and not abilityOrigin and d.mining and d.role=='Striker') then
  local rate=tool=='Melt' and 5 or tool=='JellyGrenade' and 1.6 or special and 2 or .9
  r.heat=math.min(1,(r.heat or 0)+amount/math.max(1,r.maxHP-10)*rate)
  local heat=math.floor(r.heat*4+1e-6)
  local changed=heat~=(r.heatBand or 0)
  if not broken and not (fractureContext and fractureContext.noScar) and (changed or tool=='Melt' or tool=='JellyGrenade') then
   local contact=fractureContext and fractureContext.point or abilityOrigin
   local point=contact and r.part.CFrame:PointToObjectSpace(contact)/r.part.Size or Vector3.zero
   local band=math.max(1,heat)
   scene.recordToolScar(r,point,.48+.12*band,.35+.1*band,true)
  end
  if changed then
   r.heatBand=heat;r.part:SetAttribute('MeltBand',heat);shapeChanged=true
   if not broken then RoleEffects.Pulse(r.part.Position+Vector3.new(0,r.part.Size.Y*.5,0),Color3.fromRGB(255,125,56),.35,math.min(13,r.part.Size.X*1.35),.32) end
  end
 end
 if not broken and contactKind=='FieldTool' and (tool=='BowlingBall' or tool=='Crowbar' or tool=='Sledgehammer') then
  local point=r.part.CFrame:PointToObjectSpace(fractureContext.point or abilityOrigin)/r.part.Size
  if tool=='Sledgehammer' and not fractureContext.point then point=Vector3.new(0,.5,0) end
  local width=tool=='Crowbar' and .475 or tool=='Sledgehammer' and .885 or .755
  scene.recordToolScar(r,point,width,width*.78,false)
 end
 if not r.field.cfg.SelectionOnly then
  if contactKind=='Breaker' then scene.hazards:blast(r.part.Position+Vector3.new(0,r.part.Size.Y*.5+.3,0),6,20,'heavy')
  elseif special then scene.hazards:blast(r.part.Position+Vector3.new(0,r.part.Size.Y*.5+.3,0),5,14,'special') end
 end
 -- Persistent cosmetic history is emitted only by accepted authoritative hits.
 -- Observers/late joiners reconstruct the same cavities without authorizing
 -- damage from local CSG geometry, bubbles or collision debris.
 if special and d.role=='Bubbler' then
  r.bubbleBites=math.min(6,(r.bubbleBites or 0)+1);r.part:SetAttribute('BubbleBites',r.bubbleBites)
 elseif contactKind=='Breaker' and d.role=='Charger' then
  r.smashDents=math.min(6,(r.smashDents or 0)+1);r.part:SetAttribute('SmashDents',r.smashDents)
 end
 if (special and d.role=='Bubbler') or (contactKind=='Breaker' and d.role=='Charger') then
  local depth=math.clamp(1-r.hp/math.max(1,r.maxHP-10),0,1)
  r.smashPressure=(r.smashDents or 0)>=6 and math.floor(depth*6+1e-7)/6 or 0
  r.part:SetAttribute('DamageDepth',depth)
  r.part:SetAttribute('DamageAt',now)
 end
 if special then
  job.impacted=true
  if r.part:GetAttribute('EffectDrone')==d.id then
   r.part:SetAttribute('EffectContactPoint',hitSurface.point);r.part:SetAttribute('EffectContactNormal',hitSurface.normal)
   r.part:SetAttribute('EffectDepleted',broken);r.part:SetAttribute('EffectDoneAt',now)
  end
 end
 r.stage=nextStage
 if r.stage~=previous or shapeChanged then
  r.part:SetAttribute('Stage',r.stage)
  if not clusterFinish then scene.poseResource(r) end
 end
 r.part:SetAttribute('HP',actual)
 if (r.field.cfg.SelectionOnly or clusterFinish) and hitSurface then
  if cutStart then d.lastCutFX=d.beamSince end
  r.part:SetAttribute('CutContactPoint',hitSurface.point);r.part:SetAttribute('CutContactNormal',hitSurface.normal)
  local projectile=clusterHit and fractureContext.projectile or shotKind and job.projectile
  r.part:SetAttribute('CutProjectile',clusterFinish and DroneCatalog.Types[d.role].Projectile or shotKind or '')
  r.part:SetAttribute('CutProjectileFX',projectile~=nil and projectile.Parent~=nil)
  r.part:SetAttribute('CutFractured',fractured)
  r.part:SetAttribute('CutIsShot',isShot==true);r.part:SetAttribute('CutContactAt',now)
  if broken then
   r.part:SetAttribute('CrystalBreakOwner',recipient.owner)
   r.splitAt=now
   r.part:SetAttribute('CrystalSplitAt',r.splitAt)
   r.part:SetAttribute('CrystalBreakAt',now)
  end
 end
 if shotKind and hitSurface and not clusterHit then
  RoleEffects.ProjectileContact(job.projectile,hitSurface.point,hitSurface.normal,r.stage>previous,broken,shotPower>1,now)
 end
 -- An allied specialist keeps its cargo value if a laser's Aftershock finishes a layer for it.
 local specialistCut=special==true or clusterFinish or (assist and recipient~=d)
 if not broken and r.kind~='Geode' and (r.stage>previous or (r.field.cfg.SelectionOnly and not r.cargoProduced
  and Mining.looseSeamsReady(r.hp,r.maxHP,recipient.stats.earlyDrop))) then
  award(recipient,r,specialistCut,true)
 end
 if not secondary and not abilityOrigin and Mining.kind(d.owned.type)=='Red' then
  d.minePulseSerial=d.minePulseSerial+1;d.minePulseAt=now;d.minePulseTargetId=r.id
 end
 if not clusterFinish then scene.reclaimBattery(assist and recipient or d,r,broken or waiting,abilityOrigin,contactKind) end
 if broken then
  r.part:SetAttribute('BreakSerial',1);r.part.CanQuery=false;r.part.CanCollide=false;r.part.CanTouch=false;r.removeAt=now+2
  if r.kind=='Geode' then
   local core=Mining.resource(seed:NextInteger(50,100),'Core',r.hardness)
   revealed={makeResource(r.field,r.position,'Core',core.maxHP,r.ore*4,core.size)}
   for n=1,4 do
    local a=n*math.pi/2;local shard=Mining.resource(seed:NextInteger(50,70),'Shard',r.hardness)
    table.insert(revealed,makeResource(r.field,r.position+Vector3.new(math.cos(a)*4,0,math.sin(a)*4),'Shard',shard.maxHP,r.ore,shard.size))
   end
   for _,child in ipairs(revealed) do child.consumableWorked=r.consumableWorked end
  else
   award(recipient,r,specialistCut)
   -- Breaks made by an ability do not refill the buttons.
   if contactKind~='FieldTool' or not (fractureContext and (fractureContext.toolKind=='Barrage' or fractureContext.toolKind=='Shockwave')) then scene.crewBreak(recipient.owner) end
   if r.field.cfg.ContinuousCrystals and math.random()<Workshop.CRYSTAL_CHANCE then
    scene.leaveGeode(recipient,r,specialistCut)
   end
   if (recipient.stats.oreDuplicator or 0)>0 and not abilityOrigin then
    RoleEffects.Pulse(r.part.Position,Color3.fromRGB(255,211,93),.45,3.5,.20)
   end
   -- Tools never manufacture more tools, including rocks later finished by a
   -- normal drone. The rock's ordinary ore payout remains unchanged.
   if not r.consumableWorked then
    if scene.fieldTools then scene.fieldTools:onRock(p,r) end
   end
   if not r.field.junk then
    local respawnClock=r.field.cfg.ReferenceCrystals and now or r.field.respawnClock
    -- The legacy field clock can run faster with more drones. Keep the
    -- minimum delay on the server clock for both natural and planted rocks.
    -- Square fields regrow fast so the crew is never left with an empty field.
    local wait=r.field.cfg.WholeField and C.SquareRockRespawn or C.MinimumRockRespawn
    local vacancy={at=respawnClock+wait+(r.field.cfg.WholeField and 0 or r.field.cfg.Respawn),regrowAt=now+wait,siteIndex=r.siteIndex}
    if r.field.cfg.ContinuousCrystals then vacancy.position=r.position end
    vacancy.landmark=r.landmark;vacancy.landmarkMineral=r.landmarkMineral
    if r.field.cfg.SelectionOnly and d.squareJob and d.squareJob==p.miningSquare then
     vacancy.owner=d.owner;vacancy.position=r.position
    end
    table.insert(r.field.respawnQueue,vacancy)
   end
  end
 end
 if not secondary and not abilityOrigin and not clusterFinish then
  local secondaryId
  if (d.stats.forkFraction or 0)>0 then secondaryId=secondaryMining(d,r,baseAmount*d.stats.forkFraction,d.stats.forkRange or 6) end
  if (d.stats.aftershock or 0)>0 and (broken or r.stage>previous) then
   local echoed=secondaryMining(d,r,(r.maxHP-10)*d.stats.aftershock/discoverySpeed,9,r.field.cfg.SelectionOnly and 'Aftershock' or nil)
   if echoed then
    secondaryId=echoed
    RoleEffects.Pulse(r.part.Position,Color3.fromRGB(125,208,255),1,8,.23)
   end
  end
  if Mining.kind(d.owned.type)=='Green' and r.stage>previous then
   -- Convert the capped effective echo back to base units: hitResource applies
   -- the current discovery multiplier once to every accepted contact.
   local echo=Mining.resonanceDamage(r.maxHP,d.stats.miningDPS*discoverySpeed,r.stage-previous)/discoverySpeed
   local echoed=secondaryMining(d,r,echo,Mining.RESONANCE_RANGE)
   if echoed then
    secondaryId=echoed
    d.minePulseSerial=d.minePulseSerial+1;d.minePulseAt=now;d.minePulseTargetId=r.id
   end
  end
  if broken and (secondaryId or d.stats.doubleBeam==1 or Mining.kind(d.owned.type)=='Red') then
   -- This short record is presentation only: scalar IDs/timestamps, no target,
   -- reservation, damage permission or resource reference survives retirement.
   d.mineBreakSerial=d.mineBreakSerial+1
   d.mineBreakContact={at=now,untilTime=math.max(now+.3,(r.splitAt or now)+.19),primaryId=r.id,secondaryId=secondaryId or '',beamSince=d.beamSince}
  end
  r.processingPrimary=nil
 end
 if broken then
  local workers={};for id in pairs(r.slots) do table.insert(workers,id) end;table.sort(workers)
  for _,id in ipairs(workers) do
   local worker=drones[id]
   if worker and worker.target==r then
    local manual=worker.manualTarget~=nil
    local pin=worker.squareJob
    local contact=worker.mineBreakContact
    local keepContact=contact~=nil and contact.primaryId==r.id and contact.at==now
    if not keepContact and r.field.cfg.SelectionOnly and worker.state=='Mine' and worker.mining then
     -- Cutting drones keep their last visible contact while the broken
     -- crystal is held on screen. The reservation still retires immediately.
     worker.mineBreakSerial+=1
     worker.mineBreakContact={at=now,untilTime=math.max(now+.3,(r.splitAt or now)+.19),primaryId=r.id,secondaryId='',beamSince=worker.beamSince}
     keepContact=true
    end
    if worker.specialJob and worker~=d and r.part:GetAttribute('EffectDrone')==worker.id then
     r.part:SetAttribute('EffectCancelledSerial',worker.specialJob.serial);r.part:SetAttribute('EffectType',nil)
    end
    retireTarget(worker,keepContact);worker.finishedCut=true
    -- A retired pin only finishes its existing target. A current pin may
    -- reserve a revealed core or shard inside its own boundary.
    if revealed and (not pin or pin==p.miningSquare) then
     for _,nextRock in ipairs(revealed) do
      if not next(nextRock.slots) and (not pin or scene.rockInSquare(pin,nextRock)) then
       worker.target=nextRock;worker.targetSlot=1;nextRock.slots[id]=1
       worker.squareJob=pin
       worker.manualTarget=manual and nextRock.id or nil
       worker.lingerUntil=nil;worker.lingerGoal=nil;worker.state='Travel'
       updateSlots(nextRock);break
      end
     end
    end
   else r.slots[id]=nil end
  end
  updateSlots(r)
  if special then
   d.lingerUntil=math.max(d.lingerUntil or now,job.startedAt+job.duration)
   -- A dead rock owns no work reservation. Retain only its cosmetic timeline
   -- so a yielding save can freeze the last recovery just like earlier hits.
   d.specialRecovery={part=r.part,serial=job.serial,startedAt=job.startedAt,duration=job.duration,impacted=true}
  end
 end
 if waiting then scene.releaseOpenWorkers(r) end
 return true,broken,r.stage>previous
end
scene.clusterShots={}
function scene.queueCluster(d,profile,job,hits,blastAt,finishKind)
 local shot={drone=d,profile=profile,runId=data(profile).run.id,hits=hits,square=d.squareJob,
  projectile=job.projectile,blastAt=blastAt,finishKind=finishKind}
 scene.clusterShots[shot]=true
 job.impacted=true
 for _,hit in ipairs(hits) do
  hit.rock.clusterShot=shot
  hit.rock.part:SetAttribute('BlastClusterSize',#hits)
  hit.rock.part:SetAttribute('ClusterBlackAt',now)
 end
end
local function prismCluster(d,p,path,field,radius)
 local hits=table.clone(path.hits)
 local seen={}
 local ignore={droneFolder,pickupFolder,p.player.Character}
 for _,hit in ipairs(hits) do seen[hit.rock]=true end
 for _,rock in ipairs(field.resources) do ignore[#ignore+1]=rock.part end
 for _,rock in ipairs(field.resources) do
  if seen[rock] or not clusterEligible(d,p,rock,field) then continue end
  for _,direct in ipairs(path.hits) do
   local origin=direct.rock.part.Position
   local delta=rock.part.Position-origin
   if delta.Magnitude<=radius and los(origin,rock.part.Position,nil,ignore) then
    local normal=delta.Magnitude>.01 and -delta.Unit or Vector3.yAxis
    hits[#hits+1]={rock=rock,point=rock.part.Position,normal=normal}
    break
   end
  end
 end
 return hits
end
function scene.firePrism(d,primary,job)
 if job~=d.specialJob or job.impacted or not primary.slots[d.id] then return false end
 local path=scene.prismTrace(d,primary,d.pos,false)
 if not path then return false end
 local spec=DroneCatalog.Types.Ramiel
 local profile=profiles[d.owner]
 local hits=prismCluster(d,profile,path,primary.field,spec.BlastRadius)
 local beamEnd=now+spec.BeamHold
 scene.queueCluster(d,profile,job,hits,beamEnd+spec.BlackPause,'PrismFinish')
 job.prismFired=true
 d.prismReadyAt=beamEnd+RoleConfig.RamielCloseTime
 local contacts={}
 for _,hit in ipairs(path.hits) do
  if hit~=path.selected then table.insert(contacts,hit) end
 end
 local center=primary.part.Position
 local ground=Vector3.new(center.X,primary.part:GetAttribute('GroundY') or center.Y-primary.part.Size.Y*.5,center.Z)
 if path.groundNormal and (path.endpoint-ground).Magnitude<=spec.BlastRadius*.82 then ground=path.endpoint end
 RoleEffects.PrismContact(job.projectile,path.origin,path.endpoint,path.selected,contacts,now,path.groundNormal,ground,spec.BlastRadius)
 return true
end
function scene.fireNomad(d,primary,job)
 if job~=d.specialJob or job.impacted or d.hp<=0 or d.target~=primary or resources[primary.id]~=primary
  or not primary.slots[d.id] or now<job.startedAt+job.duration*job.impact then return false end
 local p=profiles[d.owner]
 local field=primary.field
 if not healthy(p) or not clusterEligible(d,p,primary,field) or not los(job.from,job.contact,primary.part,{droneFolder,pickupFolder,p.player.Character}) then return false end
 local spec=DroneCatalog.Types.Nomad
 local center=primary.part.Position
 local ground=primary.part:GetAttribute('GroundY') or center.Y-primary.part.Size.Y*.5
 local ignore={droneFolder,pickupFolder,p.player.Character}
 for _,rock in ipairs(field.resources) do ignore[#ignore+1]=rock.part end
 local neighbors={}
 for _,rock in ipairs(field.resources) do
  if rock==primary then continue end
  local delta=rock.part.Position-center
  local distance=Vector3.new(delta.X,0,delta.Z).Magnitude
  if distance<=spec.BlastRadius and math.abs(delta.Y)<=6 and clusterEligible(d,p,rock,field)
   and los(center,rock.part.Position,nil,ignore) then
   neighbors[#neighbors+1]={rock=rock,point=rock.part.Position,normal=delta.Magnitude>.01 and delta.Unit or Vector3.yAxis,distance=distance}
  end
 end
 table.sort(neighbors,function(a,b)
  return a.distance==b.distance and a.rock.id<b.rock.id or a.distance<b.distance
 end)
 local hits={}
 for i=1,math.min(#neighbors,spec.BlastTargets-1) do hits[i]=neighbors[i] end
 hits[#hits+1]={rock=primary,point=job.contact,normal=(job.from-job.contact).Unit}
 local shot={drone=d,blastAt=now,finishKind='NomadFinish',square=d.squareJob}
 job.impacted=true
 d.nomadReadyAt=job.startedAt+job.duration
 RoleEffects.NomadContact(job.projectile,job.contact,Vector3.new(center.X,ground,center.Z),spec.BlastRadius,now)
 for _,hit in ipairs(hits) do
  local rock=hit.rock
  rock.clusterShot=shot
  hitResource(d,rock,rock.hp,false,nil,nil,'NomadFinish',{clusterHit=hit,projectile=job.projectile,clusterShot=shot})
  rock.clusterShot=nil
 end
 return true
end
function scene.stepClusterShots()
 for shot in pairs(scene.clusterShots) do
  if now<shot.blastAt then continue end
  local drone=shot.drone
  local profile=profiles[drone.owner]
  if profile==shot.profile and profile.busy and not profile.leaving then continue end
  scene.clusterShots[shot]=nil
  local valid=profile==shot.profile and healthy(profile) and data(profile).run.id==shot.runId
   and drones[drone.id]==drone and drone.hp>0
  local anyBroken=false
  for _,hit in ipairs(shot.hits) do
   local rock=hit.rock
   if rock.clusterShot~=shot then continue end
   local broken=false
   if valid and resources[rock.id]==rock then
    local accepted
    accepted,broken=hitResource(drone,rock,rock.hp,false,nil,nil,shot.finishKind,
     {clusterHit=hit,projectile=shot.projectile,clusterShot=shot})
    broken=accepted and broken
    anyBroken=anyBroken or broken
   end
   rock.clusterShot=nil
   if not broken and rock.part.Parent then
    rock.part:SetAttribute('ClusterBlackAt',nil);rock.part:SetAttribute('BlastClusterSize',nil)
   end
  end
  RoleEffects.ClusterShatter(shot.projectile,anyBroken and now or nil)
 end
end
function scene.nomadTargetScore(d,rock,distance)
 local p=profiles[d.owner]
 local spec=DroneCatalog.Types.Nomad
 local center=rock.part.Position
 local neighbors=0
 for _,other in ipairs(rock.field.resources) do
  if other==rock then continue end
  local delta=other.part.Position-center
  if delta.X^2+delta.Z^2<=spec.BlastRadius^2 and math.abs(delta.Y)<=6 and clusterEligible(d,p,other,rock.field) then
   neighbors+=1
   if neighbors==spec.BlastTargets-1 then break end
  end
 end
 return distance-7*neighbors
end
local function chooseResource(d: any,field: any,square: any?)
 local best,score,bestPriority=nil,math.huge,-math.huge
 local bestRank,bestHealth,bestUsed,hasHelp=math.huge,math.huge,math.huge,false
 local focused=square and resources[square.directId]
 if focused and (focused.paid or focused.openReady or focused.geodeRejectedOwner==d.owner or not focused.part.Parent) then square.directId=nil;focused=nil end
 local helpReady=focused~=nil or square and d.squareHelpAt and now>=d.squareHelpAt
 local definition=DroneCatalog.Types[d.role]
 local chunkCycle=square and field.cfg.SelectionOnly and definition and not definition.Projectile
  and DroneCatalog.cycle(d.role,d.owned.base.miningDPS,d.stats.miningDPS)
 for _,r in ipairs(field.resources) do
  if not r.openReady and not r.openingAt and r.geodeRejectedOwner~=d.owner and (not focused or r==focused) and not r.paid and r.hp>0 and not r.clusterShot and r.part.Parent and now>=r.readyAt and (not r.blockedUntil or not r.blockedUntil[d.id] or now>=r.blockedUntil[d.id])
   and (not square or scene.rockInSquare(square,r)) then
   local used=0
   for _ in pairs(r.slots) do used+=1 end
   local helping=square~=nil and used>0
   -- One worker per unclaimed rock, starting with the rock the player aimed
   -- the plot at. Once those are taken, reinforce the hardest remaining cut.
   local rank=if helping then 2 elseif square and square.leadId==r.id then 0 else 1
   local healthRank=helping and -r.hp or r.hp
   if square and (rank>bestRank or rank==bestRank
    and (healthRank>bestHealth or healthRank==bestHealth and used>bestUsed)) then continue end
   -- A cube laser has a vertical strike column. The old helper ring can
   -- sit beyond the rock while the simulation still credits its damage.
   local singleOverhead=field.cfg.WholeField or scene.flatFields and d.role=='Striker'
   local capacity=if singleOverhead then 1 elseif focused then math.max(10,#profiles[d.owner].drones) elseif square then 10 else r.limit
   if used<capacity and sameRockType(d,r,helping) then
    if helping and not helpReady then hasHelp=true;continue end
    local neighbors=0
    if Mining.kind(d.owned.type)=='Green' then
     for _,other in ipairs(field.resources) do
      if other~=r and not other.paid and now>=other.readyAt and (not square or scene.rockInSquare(square,other))
       and (other.position-r.position).Magnitude<=Mining.RESONANCE_RANGE then neighbors=neighbors+1;if neighbors==3 then break end end
     end
    end
    local distance=(r.position-d.pos).Magnitude
    local value=if chunkCycle and r.kind=='Crystal' then
     DroneCatalog.chunkTargetScore(d.role,chunkCycle,scene.miningWarmup(d,r),d.stats.maxStep60,r,distance)
     elseif d.role=='Nomad' then
     scene.nomadTargetScore(d,r,distance)
     elseif square and field.cfg.SelectionOnly and r.hardness>=Workshop.DEEP_CUT_HARDNESS and definition and definition.Projectile then
     DroneCatalog.projectileTargetScore(d.role,d.stats,r,distance)
     elseif square and d.role=='Charger' then
     distance*.7-math.min(r.hp,1000)*.08
     elseif d.role=='Striker' and not field.junk then
     distance+(used>0 and 10000 or 0)
     else Mining.targetScore(d.owned.type,d.stats,r,distance,neighbors)
    local priority=0
    if square and r.cargoProduced then priority=-1
    elseif square and r.lastPin==square and r.lastPinOwner==d.owner and r.hp<r.maxHP-10 then
     priority=(d.resumePin==square and d.resumeResourceId==r.id) and 2 or 1
    end
    if not best or (square and (rank<bestRank or healthRank<bestHealth or used<bestUsed))
     or priority>bestPriority or priority==bestPriority and value<score then
     best=r;score=value;bestPriority=priority
     bestRank=rank;bestHealth=healthRank;bestUsed=used
    end
   end
  end
 end
 if square then
  if best or not hasHelp then d.squareHelpAt=nil
  elseif not d.squareHelpAt then d.squareHelpAt=now+2.15+(d.slot%7)*.12 end
 end
 if best then
  local occupied={};for _,slot in pairs(best.slots) do occupied[slot]=true end
  local slot=1;while occupied[slot] do slot=slot+1 end
  best.slots[d.id]=slot;updateSlots(best);d.target=best;d.targetSlot=slot;d.warmAt=nil;d.mineCharge=0;d.mining=false
  if square and square.leadId==best.id then square.leadId=nil end
 end
 return best
end
function scene.clearSquare(p)
 if not p.miningSquare then return end
 p.miningSquare=nil
 for _,d in ipairs(p.drones) do d.thinkUntil=nil end
 p.previousSquare=nil
 p.shiftSquare=nil;p.shiftUntil=nil
 p.player:SetAttribute('MA_Selector',nil)
 p.player:SetAttribute('MA_SelectorField',nil)
 p.player:SetAttribute('MA_SelectorWidth',nil)
 p.player:SetAttribute('MA_SelectorWorking',nil)
 p.player:SetAttribute('MA_SelectorStatus',nil)
 p.player:SetAttribute('MA_SelectorFocus',nil)
 p.player:SetAttribute('MA_SelectorPrevious',nil)
 p.player:SetAttribute('MA_SelectorPreviousWidth',nil)
 p.player:SetAttribute('MA_SelectorCleared',nil)
 p.player:SetAttribute('MA_SelectorPreviousCleared',nil)
 p.player:SetAttribute('MA_SelectorTransition',nil)
end
function scene.squareInRange(position,square)
 return Mining.selectorInRange(position,square.center)
end
function scene.committedWork(d)
 return d.target~=nil and (d.warmAt~=nil or d.mining or d.specialJob~=nil
  or (d.breaker~=nil and d.breaker.phase~='Approach'))
end
function scene.finishingDiscreteCut(d)
 local field=d.field and scene.patchById[d.field]
 if not field or not field.cfg.SelectionOnly then return false end
 if d.specialJob then return true end
 local recovery=d.specialRecovery
 if recovery and now<recovery.startedAt+recovery.duration then return true end
 local phase=d.breaker and d.breaker.phase
 return phase=='Dive' or phase=='Impact' or phase=='Recover'
end
function scene.publishSquareFocus(p,square)
 local focus=resources[square.focusId]
 local receipt
 if focus and not focus.paid and focus.hp>0 and focus.part.Parent then
  local phase,foreign='Queued',false
  for id in pairs(focus.slots) do
   local worker=drones[id]
   if worker and worker.owner==p.player.UserId and worker.target==focus then
    if worker.mining or worker.specialJob or (worker.breaker and worker.breaker.phase~='Approach') then phase='Cutting';break end
    if worker.warmAt then phase='Starting' elseif phase=='Queued' then phase='Travel' end
   else foreign=true end
  end
  if focus.openingAt then phase='Opening'
  elseif focus.openReady then phase='Ready'
  elseif focus.geodeRejectedOwner==p.player.UserId then phase='Underpowered'
  elseif not healthy(p) then phase='Paused'
  elseif focus.geodeTestAt and focus.geodeTestAt>now then phase='Gathering'
  elseif foreign and phase=='Queued' then phase='Claimed' end
  receipt=phase..':'..focus.id
 elseif square.focusId then square.focusId=nil end
 if p.player:GetAttribute('MA_SelectorFocus')~=receipt then p.player:SetAttribute('MA_SelectorFocus',receipt) end
end
function scene.idleSquareStatus(p,square)
 local growing,claimed=false,false
 for _,r in ipairs(square.field.resources) do
  if r.paid or r.hp<=0 or not r.part.Parent or not scene.rockInSquare(square,r) then continue end
  if now<r.readyAt then
   growing=true
  else
   local foreign=false
   for id in pairs(r.slots) do
    local worker=drones[id]
    if worker and worker.owner~=p.player.UserId then foreign=true;break end
   end
   if not foreign then return 'Waiting' end
   claimed=true
  end
 end
 if growing then return 'Growing' end
 if claimed then return 'Claimed' end
 for _,vacancy in ipairs(square.field.respawnQueue) do
  if vacancy.owner==p.player.UserId and scene.replacementSquare(square.field,vacancy) then return 'Refilling' end
 end
 return 'NoCrystals'
end
function scene.squareCleared(square)
 for _,r in ipairs(square.field.resources) do
  if not r.paid and r.hp>0 and r.part.Parent and scene.rockInSquare(square,r) then
   square.hadRocks=true
   return false
  end
 end
 return square.hadRocks==true
end
-- Project the current jobs onto one player-facing status. This never grants
-- work or takes a reservation, and bag capacity is only a pickup concern.
function scene.publishSquareStatus(p)
 local square=p.miningSquare
 if not square then return end
 scene.publishSquareFocus(p,square)
 local working,moving,arrived,holdingTravel=false,false,false,false
 local finishing
 local available,recharging=0,0
 local cutting,shared={},false
 for _,d in ipairs(p.drones) do
  if d.hp<=0 or d.carrierId or not DroneRoles.isWorker(d.role) then continue end
  available+=1
  if d.recharging then recharging+=1 end
  if scene.committedWork(d) then
   if d.squareJob==square then
    working=true
    if d.mining or d.specialJob or d.breaker then
     shared=shared or cutting[d.target]==true
     cutting[d.target]=true
    end
   elseif d.squareJob then finishing=finishing or d.squareJob end
  elseif d.squareJob==square and d.target then moving=true
  elseif d.state=='HoldSelector' and d.holdPin==square and d.intentGoal then
   if (d.pos-d.intentGoal).Magnitude>2 then holdingTravel=true else arrived=true end
  elseif p.previousSquare and (d.lingerUntil or d.specialRecovery or d.breaker) then holdingTravel=true end
 end
 if working or arrived then square.arrived=true end
 local transition=if finishing then 'Finishing'
  elseif not square.arrived and (moving or holdingTravel or now<(square.placedAt or 0)+C.Snapshot) then 'Moving' else nil
 local previous=finishing or (transition and p.previousSquare) or nil
 p.previousSquare=previous
 local previousCenter=previous and previous.center
 local previousWidth=previous and previous.half*2
 local cleared=scene.squareCleared(square)
 local previousCleared=if previous then scene.squareCleared(previous) else nil
 if p.player:GetAttribute('MA_SelectorPreviousWidth')~=previousWidth then p.player:SetAttribute('MA_SelectorPreviousWidth',previousWidth) end
 if p.player:GetAttribute('MA_SelectorPrevious')~=previousCenter then p.player:SetAttribute('MA_SelectorPrevious',previousCenter) end
 if p.player:GetAttribute('MA_SelectorCleared')~=cleared then p.player:SetAttribute('MA_SelectorCleared',cleared) end
 if p.player:GetAttribute('MA_SelectorPreviousCleared')~=previousCleared then p.player:SetAttribute('MA_SelectorPreviousCleared',previousCleared) end
 if p.player:GetAttribute('MA_SelectorTransition')~=transition then p.player:SetAttribute('MA_SelectorTransition',transition) end
 local status=if not healthy(p) or not characterRoot(p) then 'Paused'
  elseif Pro.cargoUnits(data(p))>=scene.bagCapacity(p) and Workshop.starLevel(data(p),'autosell')==0 then 'BagFull'
  elseif working and p.shiftSquare==square and now<(p.shiftUntil or 0) then 'Surge'
  elseif scene.shiftReady(p) then 'SurgeReady'
  elseif p.compactor and p.compactor.pressJob and p.compactor.pressJob.startedAt then 'Pressing'
  elseif p.pinOreOutOfReach==square then 'LooseOre'
  elseif shared then 'SharedCut'
  elseif working then 'Working'
  elseif finishing then 'FinishingCut'
  elseif moving then 'Moving'
  elseif available==0 then 'NoMiners'
  elseif recharging==available then 'Recharging'
  elseif next(data(p).run.deliveries) then 'Hauling'
  elseif p.vacuumTarget then 'Gathering'
  else scene.idleSquareStatus(p,square)
 if p.player:GetAttribute('MA_SelectorStatus')~=status then p.player:SetAttribute('MA_SelectorStatus',status) end
 if p.player:GetAttribute('MA_SelectorWorking')~=working then p.player:SetAttribute('MA_SelectorWorking',working) end
end
function scene.releaseSquareApproach(d)
 local chargedPin=d.chargedPin
 release(d)
 d.chargedPin=chargedPin;d.squareSearchAt=nil
end
function scene.squareStep(p,d)
 if not DroneRoles.isWorker(d.role) or d.carrierId then return end
 local square=p.miningSquare
 if d.resumePin~=square then d.resumePin=nil;d.resumeResourceId=nil end
 if d.squareJob and d.squareJob~=square and not scene.committedWork(d) then scene.releaseSquareApproach(d);d.field=nil end
 if not square or d.target or d.breaker or d.specialRecovery then return end
 d.field=nil;d.autoField=nil
 if d.squareSearched~=square then d.squareHelpAt=nil end
 if now<(d.squareSearchAt or 0) and d.squareSearched==square and not d.finishedCut then return end
 d.finishedCut=nil
 d.squareSearchAt=now+.22;d.squareSearched=square
 if chooseResource(d,square.field,square) then
  d.field=square.field.id;d.squareJob=square;d.state='Travel'
  d.resumePin=nil;d.resumeResourceId=nil
 end
end
function scene.regrow(r,dt)
 if r.kind=='Geode' or r.openReady or r.openingAt then return end
 if not r.field.cfg.SelectionOnly or r.paid or r.clusterShot or not r.lastHitAt or now-r.lastHitAt<.8 or next(r.slots) then return end
 local owner=r.lastPinOwner and profiles[r.lastPinOwner]
 if owner and not owner.leaving and owner.miningSquare==r.lastPin then return end
 local maxWork=r.maxHP-10
 if r.hp>=maxWork or now<(r.nextRegenAt or 0) then return end
 r.nextRegenAt=now+.2
 r.hp=math.min(maxWork,r.hp+maxWork*.42*math.max(.2,dt))
 local previous=r.stage
 r.stage=if r.field.cfg.ContinuousCrystals then Feel.stage(r.hp,maxWork,r.stageCount)
  else Feel.stage(r.hp+10,r.maxHP,r.stageCount)
 if r.stage~=previous then
  r.part:SetAttribute('Stage',r.stage)
  scene.poseResource(r)
 end
 r.part:SetAttribute('HP',r.hp+10)
 if now>=(r.nextHealCue or 0) then r.nextHealCue=now+.48;r.part:SetAttribute('RegrowAt',now) end
end
local function eligible(d,field)
 local p=profiles[d.owner];return p and store:healthy(p.session) and characterRoot(p) and d.hp>0 and d.field==field.id and (d.pos-field.center).Magnitude<75
end
local function activeAssault(p)
 for _,field in ipairs(patches) do
  if field.e.phase=='Active' then
   for _,d in ipairs(p.drones) do if d.field==field.id and R.participates(field.e,d,data(p).run.id) then return true end end
  end
 end
 return false
end
local function grantClear(p,field)
 local key=field.cfg.Key
 if data(p).clearedFields[key] then return end
 if p.busy or not store:healthy(p.session) then p.pendingClears=p.pendingClears or {};p.pendingClears[key]=field;return end
 data(p).clearedFields[key]=true
 data(p).run.wins[key]=math.max(1,data(p).run.wins[key] or 0)
 p.dirty=true;p.publishDirty=true
 notice(p,field.cfg.Name..' unlocked permanently. Crystals keep replenishing.')
end
local function settleRuntime(p)
 if p.busy or not store:healthy(p.session) then return end
 local pending=p.pendingClears;p.pendingClears={}
 for _,field in pairs(pending or {}) do grantClear(p,field) end
end
local function encounterStep(field)
 if field.cfg.Turrets==0 or field.e.phase=='Cleared' then return end
 local defeated=true
 for _,t in ipairs(field.turrets) do if t.hp>0 then defeated=false;break end end
 if defeated then
  field.e.phase='Cleared'
  for uid in pairs(field.e.users) do local p=profiles[uid];if p then grantClear(p,field) end end
  for _,d in pairs(drones) do
   if d.field==field.id then
    release(d);d.chargeAt=nil;d.chargeTarget=nil;d.chainUntil=0
    if d.hp>0 then d.state='Travel' end
   end
  end
  field.e.roster={};field.e.users={}
  return
 end
 local active=false
 for id,record in pairs(field.e.roster) do
  local d=drones[id];local p=d and profiles[d.owner]
  if not p or d.field~=field.id or not R.participates(field.e,d,data(p).run.id) then field.e.roster[id]=nil
  else active=true end
 end
 if not active and field.e.phase=='Active' then
  field.e.phase='Guarded'
  for _,t in ipairs(field.turrets) do
   t.awake=false;t.fireAt=nil;t.lock=nil;t.model:SetAttribute('Awake',false);t.model:SetAttribute('Telegraph',false)
  end
 end
end
local function hurtDrone(d,damage)
 local absorbed=math.min(d.shield or 0,damage);d.shield=(d.shield or 0)-absorbed;damage=damage-absorbed
 if damage<=0 then return end
 if damage>=d.hp then kill(d) else d.hp=d.hp-damage end
end
local function turretStep(field: any)
 if field.e.phase~='Active' then
  for _,t in ipairs(field.turrets) do t.fireAt=nil;t.lock=nil;t.model:SetAttribute('Telegraph',false) end;return
 end
 for _,t in ipairs(field.turrets) do
  if t.hp>0 then
   if t.fireAt then
    local d=t.lock;local p=d and profiles[d.owner]
    if p and p.busy then t.fireAt=now+.2;t.model:SetAttribute('FireAt',t.fireAt)
    elseif not d or not p or not R.participates(field.e,d,data(p).run.id) then t.fireAt=nil;t.lock=nil;t.nextShot=now+1
    elseif now>=t.fireAt then
     scene.hazards:beam(t.emitter.Position,t.aim,field.cfg.Damage,'turret')
     local hit=(d.pos-t.aim).Magnitude<=3.5 and (d.pos-t.emitter.Position).Magnitude<55 and los(t.emitter.Position,t.aim,d.model,{t.model,droneFolder})
     if hit then
      local stats=field.e.roster[d.id].stats;hurtDrone(d,field.cfg.Damage*(1-(stats.damageReduction or 0)))
     end
     t.model:SetAttribute('ShotContact',hit and d.pos or nil);t.model:SetAttribute('ShotAt',now)
     t.shotSerial=t.shotSerial+1;t.model:SetAttribute('ShotSerial',t.shotSerial)
     t.fireAt=nil;t.lock=nil;t.nextShot=now+(field.cfg.ShotCooldown or 1.6)
    end
   elseif now>=t.nextShot then
    local best,dist=nil,55
    for _,d in pairs(drones) do
     local p=profiles[d.owner];local n=(d.pos-t.emitter.Position).Magnitude
     if p and R.participates(field.e,d,data(p).run.id) and eligible(d,field) and n<dist and los(t.emitter.Position,d.pos,d.model,{t.model,droneFolder}) then best=d;dist=n end
    end
    if best then t.lock=best;t.aim=best.pos;t.fireAt=now+.8;t.model:SetAttribute('Aim',t.aim);t.model:SetAttribute('FireAt',t.fireAt) end
   end
  end
  t.model:SetAttribute('Telegraph',t.fireAt~=nil);publishTurretHealth(t)
 end
end
local function combatHit(d,field,target,stats)
 local p=profiles[d.owner]
 if not healthy(p) or not R.participates(field.e,d,data(p).run.id) or target.hp<=0 then return end
 local damage=stats.shotDamage
 if target.hp<=field.cfg.TurretHP*.35 then damage=damage*(stats.finisherMultiplier or 1) end
 if (stats.critChance or 0)>0 and seed:NextNumber()<stats.critChance then damage=damage*2;d.lastCritAt=now end
 d.shotSerial=(d.shotSerial or 0)+1;d.lastShotAt=now
 local dealt=math.min(target.hp,damage);target.hp=math.max(0,target.hp-damage)
 scene.hazards:beam(d.pos,target.emitter.Position,12,'combat')
 local kills=target.hp<=0 and 1 or 0
 if dealt>0 then R.markContribution(field.e,d.owner,data(p).run.id) end
 if (stats.splashFraction or 0)>0 then
  for _,other in ipairs(field.turrets) do
   if other~=target and other.hp>0 and (other.emitter.Position-target.emitter.Position).Magnitude<=(stats.splashRange or 6) and (other.emitter.Position-d.pos).Magnitude<=stats.range and los(d.pos,other.emitter.Position,other.model,{droneFolder}) then
    other.hp=math.max(0,other.hp-damage*stats.splashFraction);if other.hp<=0 then kills=kills+1 end
    publishTurretHealth(other)
    d.chainTarget=other.emitter.Position;d.chainTargetId=other.model:GetAttribute('TurretId');d.chainUntil=now+.2;break
   end
  end
 end
 if kills>0 and (stats.salvageFraction or 0)>0 then
  d.hp=math.min(d.stats.maxHealth,d.hp+d.owned.base.maxHealth*stats.salvageFraction*kills)
  d.model:SetAttribute('RepairSerial',(d.model:GetAttribute('RepairSerial') or 0)+1)
 end
 publishTurretHealth(target)
end
local function travelSpeed(d)
 local tuning=RoleConfig.Prominent[d.role]
 local roleScale=tuning and tuning.speed or 1
 local returning=d.state=='Travel' and d.chargedPin and d.chargedPin==d.squareJob
 if d.state=='ToCharge' or returning then
  local p=profiles[d.owner]
  local fieldCharge=p and p.miningSquare and (p.fieldCharge or 0)>0
  local boost=p and (returning or not fieldCharge) and Workshop.chargeSpeed(data(p)) or 1
  return d.stats.maxStep60*1.5*boost*roleScale
 end
 local baseSpeed=d.stats.maxStep60
 if d.state=='Follow' then
  local agility=scene.followAgility(d)
  local variation=d.swarmTraits and 1+(d.swarmTraits.speed-1)*.35*(d.swarmCruise or 0) or 1
  baseSpeed=math.min(math.max(baseSpeed,.39*agility)*variation*(1+.24*agility),math.max(.5,baseSpeed))
 end
 local speed=baseSpeed*roleScale*(d.role=='Medic' and .68 or (d.role=='Courier' and (d.loadSpeed or 1)*(1+(d.stats.fullAuto or 0)) or (d.state=='BreakerDive' and 2.5 or 1)))
 if scene.flatFields and d.state~='BreakerDive' then
  -- Drones are slower than the player and differ a little from each other.
  d.swarmTraits=d.swarmTraits or Feel.swarmTraits(d.id)
  speed=math.min(speed,Feel.droneCruiseStep(d.swarmTraits,d.goal and (d.goal-d.pos).Magnitude or 0))
 end
 return speed
end
-- The rock folk (Shops.RockFolk) are solid to drones (playtest, Dec 9: a
-- miner hovered inside Garnet while its owner talked to it). A point inside
-- one is put back on its edge; Helpers fly the same way (ctx.clear).
function scene.clearOfFolk(at)
 local D=Config.DigCube
 if scene.folkFor~=D.biomeSeed or not scene.folk then
  scene.folkFor=D.biomeSeed;scene.folk={}
  local RF=Shops.RockFolk
  local ok,sites=pcall(function() return RF.sites(D,Config.OreSpires.sites(D)) end)
  for _,s in ipairs(ok and type(sites)=='table' and sites or {}) do
   local shape=RF.SHAPES[s.rock.id]
   if shape then table.insert(scene.folk,{c=Vector3.new(s.x,s.y,s.z),r=shape.size*math.max(shape.w,shape.h,shape.d)+2}) end
  end
 end
 for _,f in ipairs(scene.folk) do
  local off=at-f.c
  local m=off.Magnitude
  if m<f.r then return f.c+(m>.01 and off/m or Vector3.yAxis)*f.r end
 end
 return at
end
local function move(d,goal,dt)
 goal=scene.clearOfFolk(goal)
 d.intentGoal=goal
 local formation=d.state=='Follow' or d.state=='HoldSelector' or d.state=='Waiting'
 if formation or not scene.runStart or scene.flatFields then d.descentOrigin=nil
 elseif d.lastMoveFormation and d.pos.Y-goal.Y>2.5 then d.descentOrigin=d.pos end
 d.lastMoveFormation=formation
 local descentProgress=1
 if d.descentOrigin then
  goal,descentProgress=Feel.descentGoal(d.descentOrigin,d.pos,goal)
  if descentProgress>=1 then d.descentOrigin=nil end
 end
 local settling=d.target~=nil or d.digJob~=nil or d.state=='ToCharge' or d.state=='BreakerRecover' or d.state=='GrowRecover' or d.state=='Deliver' or d.state=='Collect' or d.state=='Pickup' or d.state=='GrowApproach' or d.state=='Plant' or d.state=='Intake'
  or d.state=='HoldSelector' or d.state=='Waiting' or d.state=='StorageFull' and d.deployedCarrier
 local weight=d.state=='Thinking' and 0 or (d.state=='Recover' or d.state=='Vacuum' and (goal-d.pos).Magnitude<1) and 0
  or (settling and math.clamp(((goal-d.pos).Magnitude-1)/5,0,1) or 1)
 -- Calm escort/holding pressure; strong predictive passing is for job travel.
 local escort=d.state=='Follow' or d.state=='HoldSelector' or d.state=='Waiting' or d.state=='StorageFull' and d.deployedCarrier
 local flock=scene.flatFields and (escort and 1 or .45) or nil
 local desired=Feel.swarmOffset(d.pos,d.id,swarmGrid,weight,flock)*Feel.SwarmForce*(escort and (flock and 1.1 or .22) or (flock and .45 or .18)+.82*descentProgress)
 if flock then desired=Vector3.new(desired.X,0,desired.Z) end
 d.flightSteering=weight==0 and Vector3.zero or Feel.smoothSwarm(d.flightSteering,desired,dt)
 d.goal=goal
 local work=d.target~=nil or d.digJob~=nil or d.state=='ToCharge' or d.state=='Deliver' or d.state=='BreakerDive' or d.state=='BreakerRecover' or d.state=='Recover' or d.state=='Plant' or d.state=='GrowApproach' or d.state=='Intake'
 local speed=travelSpeed(d)
 local flight=RoleConfig.Prominent[d.role]
 local response=d.orePickupId and d.state=='Collect' and Workshop.COURIER_APPROACH_RESPONSE or flight and flight.response
  or 1
 if d.state=='Follow' then response+=.28*scene.followAgility(d) end
 if scene.flatFields and not d.target and not d.digJob then
  -- Softer, floatier thrust while cruising; each drone reacts at its own pace.
  -- (A dig job travels like a committed field job: with the floaty cruise,
  -- dig drones spent 55-80% of their time drifting to the next chunk.)
  d.swarmTraits=d.swarmTraits or Feel.swarmTraits(d.id)
  -- (Dec 6: a wider spread, so some drones are clearly snappier than others.)
  response*=.34+.56*(d.swarmTraits.rate-.68)/.64
 end
 d.flightResponse=response;d.flightWork=work;d.flightSpeed=speed
 d.pos,d.velocity=Feel.inertialApproach(d.pos,goal,d.velocity,speed,dt,work,nil,response,d.flightMass,d.flightSteering)
 d.pos=scene.clearOfFolk(d.pos) -- (it slides round one in its way)
 local yaw=Feel.flightYaw(d.pos,goal,d.velocity,d.yaw)
 d.yaw=Feel.approachYaw(d.yaw,yaw,dt*(flight and flight.turn or 1))
 -- Fixed-rate logical motion; snapshotDrone publishes its physical proxy.
end
function scene.followAgility(d)
 local prominent=RoleConfig.Prominent[d.role]
 local span=prominent and prominent.span or RoleConfig.HullSpans[d.role] or 2.75
 return math.clamp((2.8-span)/.65,0,1)
end
function scene.followHeight(d)
 if scene.flatFields then return scene.cubeCruiseHeight end
 local agility=scene.followAgility(d)
 if scene.runStart then
  return Feel.quarryFollowHeight(d.role,0,0)-7*agility
 end
 return Feel.ReferenceFollowHeight-3*agility
end
function scene.followGoal(d,position,count,velocity,dt)
 if d.role=='Nomad' and not scene.flatFields then return Feel.followGoal(position,d.slot,count,now,d.owned.base.maxStep60,false,d.flightHeight) end
 local goal
 d.swarmTraits=d.swarmTraits or Feel.swarmTraits(d.id)
 if scene.flatFields then
  goal=Feel.boidFollow(position,velocity or Vector3.zero,d.swarmTraits,now,d.slot,nil,velocity and d.owner or nil)
  return Vector3.new(goal.X,scene.cruiseFloor(position.Y)+scene.cubeCruiseHeight,goal.Z)
 end
 local p=profiles[d.owner]
 local ring=p and p.followRing and p.followRing[d.id]
 if not ring then
  local delta=d.pos-position
  local _,member=next(p and p.followRing or {})
  ring={angle=delta.X^2+delta.Z^2>.01 and math.atan2(delta.Z,delta.X) or d.swarmTraits.phase,radius=member and member.radius or Feel.ringRadius(0)}
 end
 goal,d.swarmCruise=Feel.swarmFollow(position,velocity or Vector3.zero,d.slot,count,now,
  scene.followHeight(d),d.swarmTraits,d.swarmCruise,dt or C.Tick,ring)
 if scene.flatFields then return Vector3.new(goal.X,scene.cruiseFloor(position.Y)+scene.cubeCruiseHeight,goal.Z) end
 return goal
end
function scene.movePlotQueue(queue,dt)
 local goals=Feel.plotQueueSlots(queue.drones,queue.edge,queue.axis,queue.length,queue.height)
 for _,worker in ipairs(queue.drones) do move(worker,goals[worker.id],dt) end
end
function scene.waitAtPlot(d,p,field,square,dt)
 local site=square or field
 p.plotWaitEdges=p.plotWaitEdges or {}
 local layout=square and square.waitEdge or not square and p.plotWaitEdges[field.id]
 if not layout then
  local frame,halfX,halfZ
  if square then frame=CFrame.new(square.center);halfX,halfZ=square.half,square.half
  else
   local size=field.part.Size
   frame=field.part.CFrame*CFrame.new(0,size.Y*.5,0);halfX,halfZ=size.X*.5,size.Z*.5
  end
  local hr=characterRoot(p)
  local edge,axis,length=Feel.plotQueueEdge(frame,halfX,halfZ,hr and hr.Position or home)
  layout={edge=edge,axis=axis,length=length,height=square and (scene.flatFields and scene.cubeCruiseHeight or scene.runStart and 19.6 or Feel.ReferenceFollowHeight) or 10}
  if square then square.waitEdge=layout else p.plotWaitEdges[field.id]=layout end
 end
 if not scene.plotQueues then
  scene.movePlotQueue({drones={d},edge=layout.edge,axis=layout.axis,length=layout.length,height=layout.height},dt)
  return
 end
 local bySite=scene.plotQueues[p]
 if not bySite then bySite={};scene.plotQueues[p]=bySite end
 local queue=bySite[site]
 if not queue then queue=table.clone(layout);queue.drones={};bySite[site]=queue end
 table.insert(queue.drones,d)
end
function scene.flushPlotQueues(dt)
 local queues=scene.plotQueues;scene.plotQueues=nil
 for _,bySite in pairs(queues) do
  for _,queue in pairs(bySite) do scene.movePlotQueue(queue,dt) end
 end
end
function scene.holdSquare(d,p,dt)
 local square=p.miningSquare
 if not square or d.carrierId then return false end
 d.mining=false;d.state='HoldSelector';d.holdPin=square
 scene.waitAtPlot(d,p,square.field,square,dt)
 return true
end
local function supportDrone(d: any,p: any,hr: any,dt: number)
 if d.target or d.combatTarget then release(d) end
 local best,score=nil,math.huge
 for _,ally in ipairs(p.drones) do
  if ally~=d and ally.hp>0 and ally.role~='Courier' and (not p.miningSquare or not ally.recharging and scene.squareInRange(ally.pos,p.miningSquare)) then
   local distance=(ally.pos-d.pos).Magnitude
   local injured=ally.hp<ally.stats.maxHealth
   local rank=(injured and -1000 or 0)+(ally.target and -100 or 0)+distance
   if rank<score then best,score=ally,rank end
  end
 end
 if d.repairTarget then
  if d.repairTarget.hp>0 and d.repairTarget.hp<d.repairTarget.stats.maxHealth then best=d.repairTarget
  else d.repairTarget=nil;d.repairChargeAt=nil;d.healTargetId=nil end
 end
 if (not best or (best.hp>=best.stats.maxHealth and not best.target)) and now>=(d.healUntil or 0) then
  d.state='Follow';d.mining=false;d.healTargetId=nil
  if scene.holdSquare(d,p,dt) then return end
  move(d,scene.followGoal(d,hr.Position,#p.drones,hr.AssemblyLinearVelocity,dt),dt);return
 end
 local goal=best and best.pos+Vector3.new(2,1,2) or hr.Position+Vector3.new(3,d.flightHeight,3)
 d.state='Support';d.mining=false;move(d,goal,dt)
 local inRange=best and best.hp>0 and best.hp<best.stats.maxHealth and (best.pos-d.pos).Magnitude<=RoleConfig.Types.Medic.AttackRange and los(d.pos,best.pos,best.model,{droneFolder,p.player.Character})
 if inRange and now>=(d.healAt or 0) then
  if not d.repairChargeAt then d.repairChargeAt=now;d.repairTarget=best;d.healTargetId=best.id end
  if now-d.repairChargeAt>=RoleConfig.Types.Medic.ChargeWindup then
   best.hp=math.min(best.stats.maxHealth,best.hp+(d.stats.healAmount or RoleConfig.Types.Medic.HealAmount))
   d.healAt=d.repairChargeAt+RoleConfig.Types.Medic.AttackCooldown;d.healTargetId=best.id;d.healUntil=now+.45
   d.repairChargeAt=nil;d.repairTarget=nil
   best.model:SetAttribute('RepairSerial',(best.model:GetAttribute('RepairSerial') or 0)+1)
  end
 else d.repairChargeAt=nil;d.repairTarget=nil end
 if d.repairChargeAt then d.state='RepairCharge'
 elseif now<(d.healUntil or 0) then d.state='Heal'
 else d.healTargetId=nil end
end
local function attackDrone(d: any,field: any,dt: number)
   release(d,true);local target,dist=nil,math.huge
   for _,t in ipairs(field.turrets) do local n=(t.emitter.Position-d.pos).Magnitude;if t.hp>0 and n<dist then target=t;dist=n end end
   if target then
    local stats=field.e.roster[d.id].stats
    local side=d.evade%2==0 and 1 or -1
    local offset=Vector3.new(side*(11+(d.slot%3)*3),10+((d.flightHeight or Feel.FollowHeight)-Feel.FollowHeight),11)
    local goal=target.emitter.Position+offset.Unit*math.min(offset.Magnitude,stats.range*.92)
    d.state='Attack';move(d,goal,dt)
    if (d.pos-target.emitter.Position).Magnitude<=stats.range and los(d.pos,target.emitter.Position,target.model,{droneFolder}) then
     d.combatTarget=target;d.mining=true;d.targetPosition=target.emitter.Position
     if d.role=='Charger' then
      if d.chargeTarget and d.chargeTarget~=target then d.chargeAt=nil;d.chargeTarget=nil end
      if not d.chargeAt and now>=d.shotAt then
       d.chargeAt=now+(RoleConfig.Types.Charger.ChargeWindup or .85);d.chargeTarget=target;RoleEffects.Charge(d.emitter.Position,target.emitter.Position,false)
      elseif d.chargeAt and now>=d.chargeAt then
       local charged=Pro.clone(stats);charged.shotDamage=stats.shotDamage*1.75
       RoleEffects.Charge(d.emitter.Position,target.emitter.Position,true);combatHit(d,field,target,charged)
       d.shotAt=now+stats.shotInterval;d.chargeAt=nil;d.chargeTarget=nil
      end
     elseif now>=d.shotAt then combatHit(d,field,target,stats);d.shotAt=now+stats.shotInterval end
    else d.chargeAt=nil;d.chargeTarget=nil end
   else d.chargeAt=nil;d.chargeTarget=nil end
end
function scene.overheadWorker(d,r)
 local definition=DroneCatalog.Types[d.role]
 return r.field.cfg.SelectionOnly and d.role~='Charger'
  and (not definition or not definition.Projectile or RoleConfig.DownwardGunDepth[d.role]~=nil)
end
function scene.planMiningStations()
 local plans={}
 for _,d in pairs(drones) do
  local r=d.target
  if not r or r.paid or d.hp<=0 or d.recharging or not scene.overheadWorker(d,r) then continue end
  local p=profiles[d.owner]
  if not healthy(p) or not characterRoot(p) or now<(d.thinkUntil or 0) then continue end
  local plan=plans[r]
  if not plan then plan={active={},ranks={},approachDistance=math.huge};plans[r]=plan end
  local focused=p.miningSquare and p.miningSquare.directId==r.id
  -- A focus command reserves a seat for every miner immediately. Ordinary
  -- automatic mining retains its single approaching drone and compact queue.
  if focused or (d.warmAt or d.specialJob or d.mining) and d.workTargetId==r.id and d.workStation then
   table.insert(plan.active,d)
  else
   d.workSeat=nil
   local distance=(d.pos-r.position).Magnitude
   local current=plan.approach
   local committed=r.approachingDrone
   if not current or (d==committed or current~=committed and (distance<plan.approachDistance
    or distance==plan.approachDistance and d.id<current.id)) then
    plan.approach=d;plan.approachDistance=distance
   end
  end
 end
 for r,plan in pairs(plans) do
  table.sort(plan.active,function(a,b)
   local left,right=a.workSeat or math.huge,b.workSeat or math.huge
   if left~=right then return left<right end
   return a.id<b.id
  end)
  for rank,d in ipairs(plan.active) do plan.ranks[d]=rank;d.workSeat=rank end
  if plan.approach then plan.ranks[plan.approach]=#plan.active+1 end
  r.approachingDrone=plan.approach
 end
 scene.workPlans=plans
end
function scene.awaitWorkStation(d,p,r,dt)
 if not scene.workPlans or not scene.overheadWorker(d,r) then return false end
 local plan=scene.workPlans[r]
 if not plan then
  plan={active={},ranks={[d]=1},approach=d};scene.workPlans[r]=plan;r.approachingDrone=d
  return false
 end
 if plan.ranks[d] then return false end
 if not plan.approach then
  plan.approach=d;plan.ranks[d]=#plan.active+1;r.approachingDrone=d
  return false
 end
 d.state='Waiting';d.mining=false;d.warmAt=nil
 scene.waitAtPlot(d,p,r.field,d.squareJob,dt)
 return true
end
function scene.overheadStation(d,r,dt)
 local plan=scene.workPlans and scene.workPlans[r]
 local rank=plan and plan.ranks[d] or 1
 local station=scene.resourceStation(r,1,r.field.cfg.ContinuousCrystals)
 if RoleConfig.DownwardGunDepth[d.role] then
  station=Vector3.new(r.part.Position.X,math.max(station.Y,r.part.Position.Y+8),r.part.Position.Z)
 end
 if rank>1 then
  local inner=rank<=5
  local angle=if inner then (rank-1.5)*math.pi*.5 else (rank-6)*2*math.pi/5
  local radius=inner and 4.5 or 9.2
  if rank>10 then angle=((rank-11)%10)*2*math.pi/10;radius=9.2+(math.floor((rank-11)/10)+1)*4.7 end
  station+=Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
 end
 -- Slide into a gap when someone leaves. Retain a launched shot's station
 -- through contact; a waiting reservation never leaves an empty seat.
 if d.workTargetId==r.id and d.workStation then
  if d.specialJob and d.specialJob.launched and not d.specialJob.impacted then return d.workStation end
  station=d.workStation:Lerp(station,math.min(1,(dt or C.Tick)*3.6))
 end
 d.workTargetId=r.id;d.workStation=station
 return station
end
local function committedStation(d,r,dt)
 if scene.overheadWorker(d,r) then return scene.overheadStation(d,r,dt) end
 if d.workTargetId~=r.id then
  d.workTargetId=r.id
 d.workStation=scene.resourceStation(r,d.targetSlot,r.field.cfg.ContinuousCrystals)
  local definition=DroneCatalog.Types[d.role]
  if definition and definition.Projectile=='Nomad' then
   local approach=r.position-d.pos
   d.workYaw=approach.X^2+approach.Z^2>1 and Feel.levelYaw(d.pos,r.position,d.yaw) or d.slot*2.4
   local ground=r.part:GetAttribute('GroundY') or r.position.Y
   local frame=CFrame.new(r.position.X,ground,r.position.Z)*CFrame.Angles(0,d.workYaw,0)
   d.workStation=frame:PointToWorldSpace(Vector3.new(0,definition.StationHeight,1.43))
  elseif definition and RoleConfig.DownwardGunDepth[d.role] and r.kind~='Geode' then
   local target=r.part.Position
   d.workStation=Vector3.new(target.X,math.max(d.workStation.Y,target.Y+8),target.Z)
  elseif definition and definition.Projectile then
   local direction=d.slot*2.4
   local approach=d.pos-r.position
   if r.field.cfg.SelectionOnly and approach.X^2+approach.Z^2>1 then
    direction=math.atan2(approach.Z,approach.X)
   end
   local prism=definition.Projectile=='Prism' and r.kind~='Geode'
   local offset=prism and definition.BeamStation or 9
   local bestCount=0
   for turn=0,3 do
    local angle=direction+turn*math.pi/2
    local station=r.position+Vector3.new(math.cos(angle)*offset,prism and 6.8 or 6.3,math.sin(angle)*offset)
    if turn==0 then d.workStation=station end
    if prism then
     local path=scene.prismTrace(d,r,station,false)
     if path and #path.hits>bestCount then
      d.workStation=station;bestCount=#path.hits
      if bestCount==definition.BeamTargets then break end
     end
    elseif los(station,r.position,r.part,{droneFolder}) then d.workStation=station;break end
   end
  end

 end
 return d.workStation
end
-- A laser miner's first ignition after a rest is the long, showy charge the
-- owner asked for; hopping to the next rock re-ignites quickly so mining pace
-- is unchanged once the crew is working. Flat fields only.
scene.FIRST_CHARGE=1.9
scene.FIRST_CHARGE_REST=6
function scene.miningWarmup(d,r)
 if r and scene.flatFields and not d.mining
  and not (DroneCatalog.Types[d.role] and DroneCatalog.Types[d.role].Projectile)
  and now-(d.lastBeamAt or -math.huge)>scene.FIRST_CHARGE_REST then
  return scene.FIRST_CHARGE
 end
 -- Quarry cutters charge during the last part of their approach.
 -- Ignition upgrades can still shorten the beat.
 if r and r.field.cfg.ContinuousCrystals and d.role=='Striker' then return math.max(.05,d.stats.warmup*.25) end
 local definition=DroneCatalog.Types[d.role]
 if r and (d.role=='Ramiel' or d.role=='Nomad') then return .08 end
 if r and definition and definition.Projectile then
  return r.field.cfg.ContinuousCrystals and math.max(.065,d.stats.warmup*.28) or math.max(.08,d.stats.warmup*.52)
 end
 if r and r.field.cfg.SelectionOnly and r.kind=='Crystal' and definition and not definition.Projectile then
  return math.max(.08,d.stats.warmup/Ca.LASER_CHARGE_SCALE)
 end
 return r and math.max(.08,d.stats.warmup) or d.stats.warmup
end
local function mineDrone(d: any,p: any,field: any,dt: number)
 if d.combatTarget or d.state=='Attack' then release(d);d.chargeAt=nil;d.chargeTarget=nil end
 if d.target and (d.target.paid or not d.target.part.Parent or d.target.field~=field) then release(d) end
 -- A field order keeps the fleet moving; individual orders remain precise.
 if not field.junk and not d.target and d.autoField==field.id then chooseResource(d,field) end
 local r=d.target
 if r then
  if scene.awaitWorkStation(d,p,r,dt) then return end
  local goal=committedStation(d,r,dt);d.state='Travel';move(d,goal,dt)
  local distance=(d.pos-goal).Magnitude
  if distance<=scene.cutRange(d,r) and now>=r.readyAt and d.hp>0 and los(d.pos,r.position,r.part,{droneFolder}) then
   d.obstructedAt=nil
   d.warmAt=d.warmAt or now;d.state='Warmup'
   if now-d.warmAt>=scene.miningWarmup(d,r) then
    if not d.mining then d.beamSince=now end
    d.state='Mine';d.mining=true;d.lastBeamAt=now
    local damage,charge=Mining.step('Blue',d.mineCharge,dt,d.stats.miningDPS);d.mineCharge=charge
    if damage>0 then hitResource(d,r,damage,false,nil,nil,DroneCatalog.Types[d.role] and r.kind=='Geode' and 'SpecialShell' or nil) end
   end
  else
   d.warmAt=nil;d.mineCharge=0;d.mining=false
   if distance<=1 and now>=r.readyAt then
    d.obstructedAt=d.obstructedAt or now
    if now-d.obstructedAt>=2 then
     r.blockedUntil=r.blockedUntil or {};r.blockedUntil[d.id]=now+6;release(d)
    end
   end
  end
 else
  -- Workers without a current stone regroup with the player. Plot orders may
  -- find another stone later; manual clicks are dispatched next simulation step.
  d.state='Follow';d.mining=false
  if d.autoField==field.id then d.state='Waiting';scene.waitAtPlot(d,p,field,nil,dt);return end
  if not d.autoField then local old=d.field;d.field=nil;dropFieldIfEmpty(p,old) end
  local hr=characterRoot(p)
  move(d,scene.followGoal(d,hr.Position,#p.drones,hr.AssemblyLinearVelocity,dt),dt)
 end
end
local function specialDrone(d: any,p: any,field: any,dt: number)
 if d.specialJob and d.specialJob.prismFired and now<d.prismReadyAt then
  d.state='SpecialMine';d.mining=false
  return
 end
 if d.target and (d.target.paid or not d.target.part.Parent or d.target.field~=field) then release(d) end
 if not field.junk and not d.target and d.autoField==field.id then chooseResource(d,field) end
 local r=d.target
 if not r or r.kind=='Geode' then mineDrone(d,p,field,dt);return end
 local definition=DroneCatalog.Types[d.role]
 local projectile=definition.Projectile
 if scene.awaitWorkStation(d,p,r,dt) then return end
 local goal=committedStation(d,r,dt);local yaw=d.yaw;d.state='Travel';d.mining=false;move(d,goal,dt)
 local job=d.specialJob
 if d.role=='Needler' and job and job.impacted and now+1e-6>=job.startedAt+job.duration then
  d.nextNeedleAt=job.startedAt+job.duration;d.specialJob=nil;job=nil
 end
 local arrived=Feel.canMine((d.pos-goal).Magnitude,now>=r.readyAt,true,d.hp>0)
 -- A gun must earn its original firing station before it can launch. Once
 -- the shot is in flight, the hull is free to recoil within a bounded area.
 if job and job.launched and (d.pos-goal).Magnitude<=3 then arrived=true end
 if d.role=='Needler' and d.warmAt and (job or d.nextNeedleAt)
  and now>=r.readyAt and (d.pos-goal).Magnitude<=2.5 then arrived=true end
 if projectile and not RoleConfig.DownwardGunDepth[d.role] and arrived then
  d.yaw=Feel.approachYaw(yaw,d.workYaw or Feel.levelYaw(d.pos,r.position,yaw),dt*((RoleConfig.Prominent[d.role] or {}).turn or 1))
 end
 local warmup=scene.miningWarmup(d,r)+(projectile and not d.workShotStarted and ((d.slot*7)%11)*(r.field.cfg.ContinuousCrystals and .006 or .012) or 0)
 local starting=not job and d.warmAt and now-d.warmAt>=warmup
 local contacting=job and not job.impacted and now>=job.startedAt+job.duration*job.impact
 if arrived and (d.specialClear==nil or now>=(d.specialQueryAt or 0) or starting or contacting) then
  -- Monitor obstruction at snapshot cadence, with fresh checks at startup
  -- and the actual contact. Cosmetic recovery never adds damage.
  if projectile=='Prism' then
   d.specialClear=scene.prismTrace(d,r,d.pos,true)~=nil
  else d.specialClear=los(job and job.launched and job.from or d.pos,job and job.launched and job.contact or r.position,r.part,{droneFolder}) end
  d.specialQueryAt=now+C.Snapshot
 end
 if not arrived or not d.specialClear then
  if (d.pos-goal).Magnitude<=1 and now>=r.readyAt then
   r.blockedUntil=r.blockedUntil or {};r.blockedUntil[d.id]=now+3;release(d)
  elseif d.specialJob then release(d) else d.warmAt=nil end;return
 end
 d.warmAt=d.warmAt or now;d.state='Warmup'
 if now-d.warmAt<warmup then return end
 if not d.specialJob then
  if projectile=='Prism' and now<(d.prismReadyAt or 0) or projectile=='Nomad' and now<(d.nomadReadyAt or 0) then return end
  if not projectile then
   local active=drones[r.part:GetAttribute('EffectDrone')]
   if active and active~=d and active.target==r and active.specialJob then return end
  end
  d.workShotStarted=true
  local cycle=DroneCatalog.cycle(d.role,d.owned.base.miningDPS,d.stats.miningDPS)
  if not cycle then return end
  r.specialSerial=(r.specialSerial or 0)+1
  local started=d.role=='Needler' and math.clamp(d.nextNeedleAt or now,now-C.Tick,now) or now
  d.specialJob={targetId=r.id,serial=r.specialSerial,startedAt=started,duration=cycle.duration,impact=cycle.impact,damage=cycle.damage,impacted=false}
  if projectile then
   local vector=r.part.Position-d.pos
   local from=projectile=='Nomad' and (CFrame.new(goal)*CFrame.Angles(0,d.workYaw,0)):PointToWorldSpace(RoleConfig.NomadDropOffset) or d.pos+vector.Unit*.9
   local depth=RoleConfig.DownwardGunDepth[d.role]
   if depth then from=d.pos-Vector3.yAxis*(depth*d.model:GetScale()) end
   local query=RaycastParams.new();query.FilterType=Enum.RaycastFilterType.Include;query.FilterDescendantsInstances={r.part}
   local target=r.part.Position
   local contact=workspace:Raycast(from,target-from,query)
   local aim=contact and contact.Position or target
   if depth and not los(from,aim,r.part,{droneFolder}) then
    release(d);r.blockedUntil=r.blockedUntil or {};r.blockedUntil[d.id]=now+3;return
   end
   if projectile=='Prism' then
    local path=scene.prismTrace(d,r,d.pos,true)
    if path then from=path.origin;aim=path.selected.point end
   end
   -- Keep Ramiel's filmed beats on their original clock. Mining rate can
   -- shorten downtime but cannot speed up the transformation.
   local windup=(projectile=='Prism' or projectile=='Nomad') and definition.Windup or math.min(definition.Windup,cycle.duration*.38)
   local flight=definition.Flight
   local visualRecovery=definition.BeamHold and definition.BeamHold+RoleConfig.RamielCloseTime
   local recovery=visualRecovery and visualRecovery+.075 or definition.Recovery or .10
   d.specialJob.duration=math.max(cycle.duration,windup+flight+recovery);d.specialJob.impact=(windup+flight)/d.specialJob.duration
   d.specialJob.from=from;d.specialJob.contact=aim;d.specialJob.windup=windup
   local ground=projectile=='Nomad' and (r.part:GetAttribute('GroundY') or r.position.Y-r.part.Size.Y*.5) or nil
   d.specialJob.projectile=RoleEffects.Projectile(projectile,from,aim,RoleConfig.Types[d.role].Color,started,windup,flight,d.id,r.id,r.part.CFrame:PointToObjectSpace(aim)/r.part.Size,definition.BeamHold,visualRecovery,ground)
  else
   for key,value in pairs({EffectType=d.role,EffectStartedAt=now,EffectDuration=cycle.duration,EffectImpact=cycle.impact,EffectDoneAt=0,EffectDepleted=false,EffectOwner=d.owner,EffectDrone=d.id,EffectPausedAt=0}) do r.part:SetAttribute(key,value) end
   r.part:SetAttribute('EffectSerial',r.specialSerial)
  end
 end
 d.state='SpecialMine'
 job=d.specialJob
 if (d.role=='Needler' or d.role=='Ballcaster') and job.windup and not job.launched and now>=job.startedAt+job.windup then
  job.launched=true
  local impulse=Feel.gunImpulse(d.role,job.from,job.contact,d.flightMass)
  d.velocity+=impulse
  d.model:SetAttribute('FlightImpulse',impulse)
  d.model:SetAttribute('FlightImpulseAt',now)
 end
 if not job.impacted and now>=job.startedAt+job.duration*job.impact then
  local accepted
  if projectile=='Prism' then accepted=scene.firePrism(d,r,job)
  elseif projectile=='Nomad' then accepted=scene.fireNomad(d,r,job)
  else accepted=hitResource(d,r,job.damage,false,nil,nil,'Special') end
  if not accepted then
   r.blockedUntil=r.blockedUntil or {};r.blockedUntil[d.id]=now+3;release(d);return
  end
 end
 -- Keep the same reservation during recovery. A new serial can begin only
 -- after the current complete gesture; no extra warmup or overlapping hits.
 if d.role~='Needler' and d.specialJob==job and job.impacted and now>=job.startedAt+job.duration then
  d.specialJob=nil
  if d.squareJob~=p.miningSquare then d.warmAt=nil end
 end
end
local roleAbilityStep
local function followRole(d,p,hr,dt,state)
 if scene.holdSquare(d,p,dt) then return end
 d.mining=false;d.state=state or 'Follow'
 move(d,scene.followGoal(d,hr.Position,#p.drones,hr.AssemblyLinearVelocity,dt),dt)
end
local function roleNodes(p,field,worker)
 local list={}
 for _,r in ipairs(field.resources) do
  local eligible=not worker or ((not r.blockedUntil or now>=(r.blockedUntil[worker.id] or 0)) and sameRockType(worker,r));local count=0
  for id in pairs(r.slots) do count+=1;local worker=drones[id];if not worker or worker.owner~=p.player.UserId then eligible=false end end
  if r.part.Parent then table.insert(list,{id=r.id,hp=r.hp,maxHP=r.maxHP,kind=r.kind,x=r.position.X,y=r.position.Y,z=r.position.Z,readyAt=r.readyAt,paid=r.paid,eligible=eligible and count<r.limit}) end
 end
 return list
end
local function workingField(p,hr)
 local field=p.workField and scene.patchById[p.workField]
 if field and not activeAssault(p) and playerCanMine(p,field) and nearMiningField(hr.Position,field) then return field end
 return nil
end
local function growerDrone(d,p,hr,dt)
 d.mining=false
 local square=p.miningSquare
 local field=square and square.field or workingField(p,hr)
 if d.growSquare~=square then d.growSquare=square;d.growPlan=nil;d.growAt=nil end
 local vacancy=field and field.respawnQueue[1]
 if not vacancy or vacancy.landmark or now<(vacancy.regrowAt or 0) or nodeUsage(field)>=field.cfg.Count then
  d.growPlan=nil;d.growAt=nil;d.field=nil;followRole(d,p,hr,dt);return
 end
 d.field=field.id
 if now<(d.nextGrow or 0) then
  if square then followRole(d,p,hr,dt);return end
  d.state='GrowRecover';move(d,d.growRecoveryGoal or d.pos,dt);return
 end
 if not d.growPlan or d.growPlan.field~=field.id then
  d.growAt=nil
  local ok,_,plan=spawnResource(field,'Crystal',true,nil,square)
  if not ok then d.nextGrow=now+1;followRole(d,p,hr,dt);return end
  d.growPlan=plan
 end
 local spot=d.growPlan.spot
 local ground=Vector3.new(spot.X,field.part.Position.Y+field.part.Size.Y*.5,spot.Z)
 local goal=ground+Vector3.new(0,3.2,0)
 d.state='GrowApproach';move(d,goal,dt)
 if (d.pos-goal).Magnitude>.8 then d.growAt=nil;return end
 if not los(d.pos,ground,field.part,{droneFolder}) then d.growPlan=nil;d.growAt=nil;d.nextGrow=now+1;return end
 d.state='Plant'
 if not d.growAt then d.growAt=now;RoleEffects.Grow(d.pos,ground,false) end
 if now-d.growAt<DroneRoles.GROWER.plantSeconds then return end
 -- Commit one real replacement token, rechecking population and placement.
 -- Multiple growers cannot grow on top of each other or inflate field rewards.
 local ok,_,resource=spawnResource(field,'Crystal',false,d.growPlan,square)
 if ok then
  table.remove(field.respawnQueue,1)
  resource.part:SetAttribute('GrownBy',d.id)
  RoleEffects.Grow(d.pos,ground,true)
 end
 local cooldown=d.stats.growCooldown or DroneRoles.GROWER.cooldown
 if Workshop.starLevel(data(p),'cultivator')>0 then cooldown=math.min(cooldown,3) end
 d.growRecoveryGoal=goal;d.growPlan=nil;d.growAt=nil;d.nextGrow=now+(ok and cooldown or 1)
end
local function publishBreakerPhase(d,job)
 -- Publish the full transition before its world contact effects. In particular,
 -- observers must receive the powered stroke instead of holding an old windup
 -- until the next 10 Hz snapshot. SnapshotAt is the final coherence marker.
 local model=d.model
 model:PivotTo(CFrame.new(d.pos)*CFrame.Angles(0,d.yaw,0));d.publishedAttributes=nil;d.publishedPose=nil
 model:SetAttribute('Position',d.pos);model:SetAttribute('Goal',d.goal);model:SetAttribute('Velocity',d.velocity or Vector3.zero)
 model:SetAttribute('BreakerDiveStart',job.diveStart or d.pos);model:SetAttribute('BreakerImpact',job.impact)
 model:SetAttribute('BreakerPhaseAt',job.phaseAt);model:SetAttribute('BreakerDiveDuration',job.diveDuration or DroneRoles.BREAKER.diveDuration)
 model:SetAttribute('BreakerLiftFrom',job.liftFrom or false);model:SetAttribute('BreakerLiftTo',job.liftTo or false);model:SetAttribute('BreakerLiftFor',job.liftFor or 0)
 model:SetAttribute('BreakerContactSerial',d.contactSerial or 0);model:SetAttribute('BreakerContactAt',d.contactAt or 0)
 model:SetAttribute('ImpactSerial',d.impactSerial or 0);model:SetAttribute('ImpactAt',d.impactAt or 0)
 model:SetAttribute('State',d.state);model:SetAttribute('SnapshotAt',now)
end
local function breakerSurface(r)
 local ground=r.part:GetAttribute('GroundY') or r.position.Y-r.fullSize.Y*.5
 local _,top=Feel.groundedRockFrame(r.position,r.part.Size,ground,r.stage,r.stageSeed,r.part:GetAttribute('CubicRock')==false,r.referenceCrystal,r.steady,r.variedPose)
 local contact=Vector3.new(r.position.X,top,r.position.Z)
 local query=RaycastParams.new();query.FilterType=Enum.RaycastFilterType.Include;query.FilterDescendantsInstances={r.part}
 local origin=contact+Vector3.new(0,2,0)
 local hit=workspace:Raycast(origin,Vector3.new(0,-r.part.Size.Magnitude-3,0),query)
 if hit then contact=hit.Position end
 if (r.smashDents or 0)>0 then
  -- The center of the same nested ellipsoid rendered by RockDamage. The
  -- authority keeps its original query collider; contact intent follows the
  -- earned bowl floor so later strokes do not hover above an existing dent.
  local dent=r.part.CFrame:PointToWorldSpace(Vector3.new(.025,.31-.05*math.min(6,r.smashDents)-.09*(r.smashPressure or 0),.015)*r.part.Size)
  contact=Vector3.new(contact.X,math.max(ground+.08,math.min(contact.Y,dent.Y)),contact.Z)
 end
 return contact
end
local function breakerDrone(d,p,hr,field,dt)
 d.mining=false
 local job=d.breaker
 -- Recovery survives destruction of this stone, but never a recall/death.
 if job and job.phase=='Recover' then
  local phase,event=DroneRoles.stepBreaker(job,now,{valid=true,recovered=(d.pos-job.station).Magnitude<=.7 and (d.velocity or Vector3.zero).Magnitude<=1})
  d.state='BreakerRecover';move(d,job.station,dt)
  if event=='recover' then RoleEffects.BreakerPhase(d.pos,job.contact,'Recover') end
  if phase=='Complete' then d.breaker=nil end
  return
 end
 if d.target and (d.target.paid or not d.target.part.Parent or d.target.field~=field) then release(d) end
 -- Owning a breaker earns autonomous heavy-rock work after the owner chooses
 -- a rock. The ordinary miner still needs the earned Rock Scanner.
 if not field.junk and not field.cfg.SelectionOnly and not d.target and (p.workField==field.id or d.deployedCarrier) then
  local node=DroneRoles.chooseTarget('Charger',roleNodes(p,field,d),{x=d.pos.X,y=d.pos.Y,z=d.pos.Z},now)
  local r=node and resources[node.id]
  if r then
   local occupied={};for _,slot in pairs(r.slots) do occupied[slot]=true end
   local slot=1;while occupied[slot] do slot+=1 end
   r.slots[d.id]=slot;d.target=r;d.targetSlot=slot;updateSlots(r)
  end
 end
 local r=d.target
 if not r then
  if d.autoField==field.id then d.state='Waiting';scene.waitAtPlot(d,p,field,nil,dt)
  else followRole(d,p,hr,dt) end
  return
 end
 job=d.breaker
 if not job then
  local station=committedStation(d,r,dt)+Vector3.new(0,2,0)
  if not abilityLineOfSight(p,station,r) then
   r.blockedUntil=r.blockedUntil or {};r.blockedUntil[d.id]=now+6;release(d);return
  end
  job=DroneRoles.newBreaker(r.id,now);d.breaker=job
  job.windup=math.max(.08,d.stats.warmup)
  job.station=station
  job.contact=breakerSurface(r);job.contactStage=r.stage;job.contactDents=r.smashDents;job.contactPressure=r.smashPressure
  local lowest=0;local pivot=d.model:GetPivot()
  for _,part in ipairs(d.model:GetDescendants()) do if part:IsA('BasePart') and part.Transparency<1 then
   local cf=part.CFrame;local half=part.Size*.5
   for _,x in ipairs({-half.X,half.X}) do for _,y in ipairs({-half.Y,half.Y}) do for _,z in ipairs({-half.Z,half.Z}) do
    lowest=math.min(lowest,pivot:PointToObjectSpace(cf:PointToWorldSpace(Vector3.new(x,y,z))).Y)
   end end end
  end end
  job.impactClearance=math.max(.45,-lowest+.12)
  job.impact=job.contact+Vector3.new(0,job.impactClearance,0)
 end
 -- A teammate may chip the shared crystal while this weight descends or
 -- rests on it. Follow the real current surface instead of hovering over its
 -- previous size or letting the body penetrate a newly rotated fragment.
 if job.contactStage~=r.stage or job.contactDents~=r.smashDents or job.contactPressure~=r.smashPressure then
  job.contact=breakerSurface(r);job.contactStage=r.stage;job.contactDents=r.smashDents;job.contactPressure=r.smashPressure
 end
 job.impact=job.contact+Vector3.new(0,job.impactClearance,0)
 local phase=job.phase;local pose=DroneRoles.breakerPose(job,now)
 local goal=job.station+Vector3.new(0,pose.lift,0)
 if phase=='Dive' then goal=job.impact elseif phase=='Impact' then goal=job.impact end
 d.state=phase=='Approach' and 'Travel' or 'Breaker'..phase
 if phase=='Dive' and job.diveStart then
  d.goal=job.impact;d.intentGoal=job.impact;d.pos,d.velocity=Feel.powerDive(job.diveStart,job.impact,now-job.phaseAt,DroneRoles.BREAKER.diveDuration)
 elseif phase=='Impact' then
  d.pos=job.impact;d.goal=job.impact;d.intentGoal=job.impact;d.velocity=Vector3.zero
 else move(d,goal,dt) end
 local event
 phase,event=DroneRoles.stepBreaker(job,now,{valid=not r.paid and now>=r.readyAt and r.slots[d.id]~=nil,targetId=r.id,arrived=(d.pos-job.station).Magnitude<=.7,impactReached=now-job.phaseAt>=DroneRoles.BREAKER.diveDuration and (d.pos-job.impact).Magnitude<=.15})
 if phase~='Approach' then d.state='Breaker'..phase end
 if event=='windup' then publishBreakerPhase(d,job);RoleEffects.BreakerPhase(d.pos,job.contact,'Windup',r.part.Size.X)
 elseif event=='dive' then job.diveStart=d.pos;publishBreakerPhase(d,job);RoleEffects.BreakerPhase(d.pos,job.contact,'Dive',r.part.Size.X)
 elseif event=='contact' then
  d.velocity=Vector3.zero;d.pos=job.impact;d.goal=job.impact;d.intentGoal=job.impact
  d.contactSerial=(d.contactSerial or 0)+1;d.contactAt=now;publishBreakerPhase(d,job)
  RoleEffects.BreakerPhase(d.pos,job.contact,'Hold',r.part.Size.X)
 elseif event=='impact' then
  d.velocity=Vector3.zero
  -- Hold the physical weight on the surface before this single delayed fracture.
  -- The longer weight hold earns a larger hit, retaining its pre-hold work
  -- rate while the shell/perk multipliers continue to define the specialist.
  local diameter=r.part.Size.X
  if hitResource(d,r,d.stats.miningDPS*3.2,false,nil,d.pos,'Breaker') then
   d.impactSerial=(d.impactSerial or 0)+1;d.impactAt=now
   d.goal=job.station;d.intentGoal=job.station;publishBreakerPhase(d,job)
   RoleEffects.BreakerPhase(d.pos,job.contact,'Impact',diameter,r.part:GetAttribute('GroundY'))
  else
   r.blockedUntil=r.blockedUntil or {};r.blockedUntil[d.id]=now+6
   release(d)
  end
  d.breaker=job
 elseif event=='missed' or event=='canceled' then release(d) end
end
function scene.autoSellReady(p,profile,units)
 -- A full bag is sold by walking it to the counter (owner, Nov 25); only
 -- the Star Shop's Auto-sell upgrade cashes it out where you stand.
 return Workshop.starLevel(profile,'autosell')>0 and units>=Ca.capacity(profile,previewPerks(p)) and not activeAssault(p)
end
-- The join tutorial (owner, Nov 27: "add a tutorial when you join, with beam
-- arrows ... once you fill your two cell backpack, you can buy your first
-- drone in the shop"). Profile.tutorial is the step: 1 dig with the pickaxe,
-- 2 fill two of the bag's five cells, 3 sell at the Gear Shop counter, 4 buy
-- the first Mining Drone there, 5 done. MA_Tutorial carries it to
-- TutorialView, which draws the beam arrow and the line of text.
scene.TUTORIAL_CELLS=2
-- (Step 1 ends at two of the five cells, 40 of a 100 bag, as the owner first
-- put it: the Dec 3 rewrite made it the whole bag, about 60 cells dug by hand
-- before anything else happens, and the dig line stood through all of it.
-- Seen in play, Dec 7. TutorialView T.FILL.)
scene.TUTORIAL_FILL=scene.TUTORIAL_CELLS/5
-- Off for everyone since Nov 27 (Pro.TUTORIAL; owner: "disable the tutorial
-- and give back drones. add ui button to enter tutorial to test"): a new
-- start's drones fly and nothing is shown. With testing on, the Tutorial
-- button (Client, 'Tutorial') starts it over for you (p.tutorialTest,
-- MA_TutorialTest: pickaxe only, step 1, the Mining Drone back in the shop)
-- and pressing it again leaves it with every drone back.
function scene.tutorialActive(p)
 return data(p).newStart==true and (Pro.TUTORIAL or p.tutorialTest==true)
end
-- (Owner, Dec 6: "exiting the tutorial and getting all drones back should
-- unlock 4 dig layers".) Leaving the intro (the Tutorial button again, or
-- RESET) gives every More Power, so you dig all four layers (the Expert
-- Shop's depth 4; the two below owned too, so no shop sells them).
-- (Owner, Dec 8: "when you get all your droens back for testing, your
-- backpack should be like 400": the Storage Pod, Shops.THINGS bag1, goes
-- with them.)
scene.ALL_LAYERS={'dig1','dig2','dig3','bag1'}
function scene.unlockAllLayers(profile)
 profile.gear=type(profile.gear)=='table' and profile.gear or {}
 for _,id in ipairs(scene.ALL_LAYERS) do
  if Shops.GEAR_BY_ID[id] then profile.gear[id]=math.max(profile.gear[id] or 0,1) end
 end
end
function scene.tutorialToggle(p)
 if p.player:GetAttribute('MA_TestingEnabled')~=true then return end
 local profile=data(p)
 if p.tutorialTest then
  p.tutorialTest=nil
  -- (A tester's real save: out of the intro for good, the first miner's
  -- shell back on if the intro took it off.)
  profile.newStart=nil;profile.tutorial=nil;profile.opens=nil
  if p.tutorialBareId and type(profile.items)=='table' and type(profile.items.bare)=='table' then profile.items.bare[p.tutorialBareId]=nil end
  p.tutorialBareId=nil
  scene.unlockAllLayers(profile)
 else
  p.tutorialTest=true
  profile.newStart=true;profile.tutorial=1;profile.opens=nil
  if type(profile.gear)=='table' then profile.gear.miner=nil;profile.gear.ball=nil;profile.gear.mshell=nil end
  p.tutorialDug=nil;p.tutorialSold=nil;p.tutorialDropped=nil;p.tutorialGot=nil
  p.introArrived=nil;p.introBalanceAt=nil
 end
 p.dirty=true;p.publishDirty=true
 p.player:SetAttribute('MA_TutorialTest',p.tutorialTest or nil)
 rebuildFleet(p)
 scene.tutorialTick(p)
end
-- Testers (owner, Dec 3: "a test button to get back the default loadout";
-- the HUD's RESET): out of the intro for good, every drone wearing its shell
-- and flying, the free helper shells back. Money, gear and items stay.
scene.TEST_CREW={miners=2,helpers={'Vacuum','Seller','Charger'}}
function scene.defaultLoadout(p)
 if p.player:GetAttribute('MA_TestingEnabled')~=true then return end
 local profile=data(p)
 p.tutorialTest=nil;p.tutorialBareId=nil
 p.tutorialDug=nil;p.tutorialSold=nil;p.tutorialDropped=nil;p.tutorialGot=nil
 profile.newStart=nil;profile.tutorial=nil;profile.opens=nil
 scene.unlockAllLayers(profile)
 if type(profile.items)=='table' and type(profile.items.bare)=='table' then
  table.clear(profile.items.bare)
  -- (the balls those parked miners left go with them)
  local bodies=profile.items.bodies
  if type(bodies)=='table' then
   for i=#bodies,1,-1 do
    -- (its Mining Shell goes back on it, out of the backpack)
    if bodies[i].crew then table.remove(bodies,i);profile.items.mining=math.max(0,(tonumber(profile.items.mining) or 0)-1) end
   end
  end
 end
 -- The test crew (owner, Dec 6: "when there is the test crew have 2 lasers,
 -- 1 vacuum, puller, charger"): the first two miners fly, any others are
 -- parked as bare balls (their Mining Shells in the backpack: put one back on
 -- in the bay); the helper bodies are one Vacuum, one Seller (the puller) and
 -- one Charger, a spare shell given where none is owned.
 do
  local Items=Shops.Items
  local gear=scene.itemGear(p)
  local bodies=Items.bodies(profile,gear)
  local s=Items.state(profile)
  s.bare=type(s.bare)=='table' and s.bare or {}
  s.extra=type(s.extra)=='table' and s.extra or {}
  for i=#bodies,1,-1 do table.remove(bodies,i) end
  s.mining=tonumber(s.mining) or 0
  for i,owned in ipairs(profile.fleet) do
   if i>scene.TEST_CREW.miners and #bodies<Items.MAX_BODIES-#scene.TEST_CREW.helpers then
    s.bare[owned.id]=true;table.insert(bodies,{crew=owned.id});s.mining+=1
   end
  end
  for _,shell in ipairs(scene.TEST_CREW.helpers) do
   if (gear[shell] or 0)+(s.extra[shell] or 0)<1 then s.extra[shell]=1 end
   table.insert(bodies,{shell=shell})
  end
 end
 p.dirty=true;p.publishDirty=true
 p.player:SetAttribute('MA_TutorialTest',nil)
 rebuildFleet(p)
 scene.tutorialTick(p)
 if scene.helpers then scene.helpers:sync(p) end
 notice(p,'Test crew  ·  2 lasers, vacuum, puller, charger')
end
-- The intro's step while it runs (1 dig, 2 sell, 3 shell, 4 equip, 5 dig
-- again; Profile.TUTORIAL_DONE), else nil. What it has opened: the sell
-- station from 2, the shell shop from 3, the drone bay from 4, items from
-- rock from 5; the Gear Shop and everything else when it is done.
function scene.introStep(p)
 if not scene.tutorialActive(p) then return nil end
 local step=data(p).tutorial
 if type(step)~='number' or step>=Pro.TUTORIAL_DONE then return nil end
 return step
end
-- (Owner, Dec 8: "you simply start out with a drone in the tutorial": 1 your
-- drone flies in, 2 your balance, 3 down to the planet to mine, 4 sell, 5
-- back up for the Mining Shell, 6 put it on at the bay, 7 back down. Items
-- from rock wait for the end.)
scene.INTRO_OPENS={sell=4,stock=5,bay=6,items=8,decor=99}
function scene.introOpen(p,what)
 local step=scene.introStep(p)
 if not step then return scene.opened(p,what) end
 local at=scene.INTRO_OPENS[what]
 return at~=nil and step>=at
end
-- The ladder after the intro (owner, Dec 9: "make the game unlock
-- complexity like beeswarm. dont just make it throw you 5 systems at
-- once"). The intro ended with the Basic Shop, the bay, items from rock,
-- the Foreman, geodes, the rock folk, the daily square, meteors and the
-- Deco Shop all opening in the same second. Now one system opens at a time,
-- each once you have used the one before, and the Foreman's line (Orders.
-- STORY, Bee Swarm's Black Bear) names each as it comes:
--   orders   the Foreman's square, a few seconds after the bay lands
--   geodes   roping a geode, when his line reaches "What Is In There"
--   folk     the rock folk wake, once your first geode is pulled
--   daily    the DAILY square and the three daily orders, once a rock folk
--            quest is turned in (or his line reaches "Red Ground")
--   meteors  falling stars aimed near you, at "Red Ground" (5 drones)
--   decor    the Deco Shop and DECOR square, at "Down Again" (8 drones)
-- The shops, merge machine, shield and research station keep their own
-- gates (drone cores, a formula). profile.opens counts the rungs open; nil
-- is a save from before the ladder (everything open). `wait`: the least
-- seconds after the rung before, so two never open together.
scene.OPENS={
 {key='orders',wait=6},
 {key='geodes',story=3,wait=3,say='The Foreman · geodes can be roped now. Find a round stone in the rock'},
 {key='folk',lab=true,story=4,wait=12,say='Something is waking up in the meadow · go and say hello to Pebble'},
 {key='daily',folk=true,story=5,wait=25},
 {key='meteors',story=5,wait=40,say='Falling stars! Pick up what lands near you'},
 {key='decor',story=6,wait=40},
}
scene.OPEN_INDEX={}
for i,e in ipairs(scene.OPENS) do scene.OPEN_INDEX[e.key]=i end
function scene.opened(p,key)
 local i=scene.OPEN_INDEX[key]
 if not i then return true end
 if scene.introStep(p) then return false end
 local n=data(p).opens
 return n==nil or i<=n
end
-- MA_Opened: nil when everything is open, else the open rungs' keys
-- ("orders,geodes"); TacticalHUD, TutorialView and RockFolkView read it.
function scene.openedText(p)
 local profile=data(p)
 if profile.opens==nil and not scene.introStep(p) then return nil end
 local keys={}
 if not scene.introStep(p) then
  for i,e in ipairs(scene.OPENS) do if i<=(profile.opens or 0) then table.insert(keys,e.key) end end
 end
 return table.concat(keys,',')
end
-- Has rung e's trigger happened? (From the save, so a rejoin catches up.)
function scene.openReady(p,e)
 local profile=data(p)
 local story=Shops.Orders.state(profile).story
 if e.story and story>=e.story then return true end
 if e.lab and Shops.Items.labOpen(profile) then return true end
 if e.folk then
  for _,st in pairs(Shops.RockFolk.state(profile)) do
   if (st.step or 1)>1 or (st.favours or 0)>0 then return true end
  end
 end
 return e.story==nil and e.lab==nil and e.folk==nil
end
function scene.opensTick(p)
 if now<(p.opensNext or 0) then return end
 p.opensNext=now+1
 local profile=data(p)
 local n=profile.opens
 if n~=nil and not scene.introStep(p) and n<#scene.OPENS then
  local e=scene.OPENS[n+1]
  if scene.openReady(p,e) then
   -- (The wait starts when the trigger is seen, or at the rung before.)
   p.openAt=p.openAt or now+e.wait
   if now>=p.openAt then
    p.openAt=nil
    profile.opens=n+1;p.dirty=true;p.publishDirty=true
    if e.key=='daily' then p.ordersDirty=true end
    if e.say then notice(p,e.say) end
   end
  else p.openAt=nil end
 end
 local text=scene.openedText(p)
 if p.player:GetAttribute('MA_Opened')~=text then p.player:SetAttribute('MA_Opened',text) end
end
-- The drone a new start begins with (owner, Dec 8: "you spawn in, and then
-- your drone flies in from overhead and it says like this is your drone").
-- A bare body and the Drone's Gear level; `fly`: it comes down from high
-- over you (Helpers ctx.spawnAt) rather than popping in at your shoulder.
function scene.introDrone(p,fly)
 local profile=data(p)
 if Shops.gearLevel(profile,'ball')>=1 or Shops.gearLevel(profile,'miner')>=1 then return end
 scene.itemBodies(p)
 -- (A tester starting the intro over keeps the bodies they had: no more.)
 if p.tutorialTest~=true and not Shops.Items.addBall(profile) then return end
 profile.gear=type(profile.gear)=='table' and profile.gear or {}
 profile.gear.ball=1
 p.introFlyIn=fly or nil
 p.dirty=true;p.publishDirty=true
 if scene.helpers then scene.helpers:sync(p) end
end
-- The intro's first two steps end when this screen has shown them
-- (TutorialView, action IntroBeat): 'arrive' once the title has gone (the
-- drone comes then, so it is seen), 'drone' after its line, 'balance' after
-- the balance's. A beat early or out of turn does nothing.
scene.INTRO_BEAT=3
function scene.introBeat(p,payload)
 local beat=type(payload)=='table' and payload.beat
 local step=scene.introStep(p)
 local profile=data(p)
 local t=os.clock()
 if beat=='arrive' and step==1 and not p.introArrived then
  p.introArrived=t
  scene.introDrone(p,true)
 elseif beat=='drone' and step==1 and p.introArrived and t-p.introArrived>=scene.INTRO_BEAT then
  profile.tutorial=2;p.introBalanceAt=t;p.dirty=true;p.publishDirty=true
 elseif beat=='balance' and step==2 and t-(p.introBalanceAt or 0)>=scene.INTRO_BEAT then
  profile.tutorial=3;p.dirty=true;p.publishDirty=true
 end
 scene.tutorialTick(p)
end
function scene.tutorialTick(p)
 local profile=data(p)
 -- (A save started while the tutorial was on: its parked drones fly and the
 -- tutorial's Mining Drone leaves the shop.)
 if profile.newStart and not scene.tutorialActive(p) then profile.newStart=nil;profile.tutorial=nil;p.dirty=true;p.publishDirty=true end
 local step=profile.tutorial
 if not step or step>=Pro.TUTORIAL_DONE or not scene.tutorialActive(p) then
  if p.player:GetAttribute('MA_Tutorial')~=nil then p.player:SetAttribute('MA_Tutorial',nil) end
  return
 end
 local start=step
 -- (Dec 3.) 1 → 2 when the bag is full; 2 → 3 on a sale (a sale, not money
 -- in hand); 3 → 4 with the first Mining Shell bought (it lies in the bay's
 -- backpack, its drone bare); 4 → 5 once it is on; 5 → done when the first
 -- item from rock is picked up (TacticalHUD then brings in the inventory).
 -- (Dec 8: 1 and 2 end with the screen's beats, scene.introBeat. Past them
 -- you always have your drone: a save from before, or a beat that never
 -- came, gets it now without the fly-in.)
 local flying=Shops.gearLevel(profile,'miner')
 if step>=3 and Shops.gearLevel(profile,'ball')<1 and flying<1 then scene.introDrone(p,false) end
 if step==3 and Pro.cargoUnits(profile)>=math.ceil(scene.bagCapacity(p)*scene.TUTORIAL_FILL) then step=4;p.tutorialSold=nil end
 if step==4 and p.tutorialSold then step=5 end
 -- 5 buy the Mining Shell, 6 put it on at the drone bay, 7 back down to
 -- the planet. The bay step is over as soon as a miner of yours flies,
 -- however the shell got onto it.
 local items=type(profile.items)=='table' and profile.items or {}
 if step==5 and (Shops.gearLevel(profile,'mshell')>=1 or (tonumber(items.mining) or 0)>=1 or flying>=1) then step=6 end
 if step==6 and #scene.runtimeFleet(p)>0 then step=7 end
 if step==7 then
  local hr=characterRoot(p)
  if hr and not Config.DigCube.inSky(hr.Position.Y) then step=Pro.TUTORIAL_DONE end
 end
 if step~=start then
  profile.tutorial=step;p.dirty=true;p.publishDirty=true
  -- (Done: the crew's helpers come out of the ground, the HUD opens up.)
  if step>=Pro.TUTORIAL_DONE then
   rebuildFleet(p);if scene.helpers then scene.helpers:sync(p) end
   -- (And the ladder starts: scene.OPENS.)
   profile.opens=0;p.openAt=nil
  end
 end
 local shown=step<Pro.TUTORIAL_DONE and step or nil
 if p.player:GetAttribute('MA_Tutorial')~=shown then p.player:SetAttribute('MA_Tutorial',shown) end
end
-- The player list (leaderstats): money in hand and prestiges.
function scene.leaderstats(p)
 local pl=p.player;if not pl.Parent then return end
 local stats=pl:FindFirstChild('leaderstats')
 if not stats then
  stats=Instance.new('Folder');stats.Name='leaderstats'
  local money=Instance.new('IntValue');money.Name='Money';money.Parent=stats
  stats.Parent=pl
 end
 -- Prestige is off for now (owner, Dec 1: "no prestige, remove that for now").
 local old=stats:FindFirstChild('Prestige');if old then old:Destroy() end
 local profile=data(p)
 local money=stats:FindFirstChild('Money')
 if money then money.Value=math.clamp(math.floor(Shops.balance(profile,'Quartz')),0,2^53) end
end
-- The sell stations and how close counts (the same as sellBackpack and towGems).
function scene.sellStationNear(p)
 local hr=characterRoot(p)
 if not hr then return nil end
 for _,entry in ipairs({{scene.converter or scene.packStation,14},{scene.packStation,16},{shopStations.Quartz,16},{scene.groundSell,16}}) do
  local station,radius=entry[1],entry[2]
  if station and (station.Position-hr.Position).Magnitude<radius then return station end
 end
 return nil
end
function scene.emptierOffset(rank)
 return Vector3.new(rank%2==0 and 2.2 or -2.2,2.4,1)
end
function scene.emptierReady(d,profile)
 if not scene.runStart then return Pro.cargoUnits(profile)>0 end
 return Pro.droneCargoUnits(profile,d.id)>0
end
function scene.emptierCanCollect(p,drop,id,hr)
 if not drop or drop.owner~=p.player.UserId or drop.runId~=data(p).run.id
  or drop.playerPickup or not drop.raw or not Workshop.crystalCargo(drop.material) or not OreDrops.collectible(drop)
  or drop.homing or drop.pressCarrier or not drop.part.Parent
  or scene.oreExpired(drop,now) then return false end
 local position=Vector3.new(drop.x,drop.y,drop.z)
 -- Once the downward scan begins the courier owns this one stroke, even
 -- when the player places a new square before the claw closes.
 if drop.courier and drop.courier.orePickupId==id and drop.courier.oreDock and drop.courier.hp>0 then return true end
 if scene.pressPairingWindow(p,drop,position) then return false end
 local square=p.miningSquare
 return (square and drop.fieldPart==square.field.part and scene.cargoInSquare(square,position))
  or (hr.Position-position).Magnitude<=28
end
function scene.assignEmptierPickups(p)
 if not healthy(p) or now<(p.nextEmptierPlan or 0) then return end
 p.nextEmptierPlan=now+.20
 local hr=characterRoot(p)
 if not hr then return end
 local profile=data(p)
 local reserved,available={},{}
 local capacity=Workshop.emptierBatch(profile)
 for _,d in ipairs(p.drones) do
  if d.role~='Courier' then continue end
  if d.hp<=0 or d.carrierId or profile.run.deliveries[d.id]
   or d.oreSeatUntil or not d.oreDock and now<(d.thinkUntil or 0) or now<(d.collectAfter or 0) or scene.emptierReady(d,profile) then
   d.orePickupId=nil
   continue
  end
  local id=d.orePickupId
  if id and not reserved[id] and scene.emptierCanCollect(p,pickups[id],id,hr) then
   reserved[id]=true
  else
   d.orePickupId=nil
   table.insert(available,d)
  end
 end
 for _,d in ipairs(available) do
  local best,bestSize,bestDistance
  local space=capacity-Pro.droneCargoUnits(profile,d.id)
  for id,drop in pairs(pickups) do
   if reserved[id] or drop.units>space or not scene.emptierCanCollect(p,drop,id,hr)
    or (d.oreBlockedId==id and now<(d.pickupRetryAt or 0)) then continue end
   local position=Vector3.new(drop.x,drop.y,drop.z)
   local size=Mining.sizeTier(drop.modifiers)
   local distance=(d.pos-position).Magnitude
   if not best or size<bestSize or size==bestSize and (distance<bestDistance or distance==bestDistance and id<best) then
    best,bestSize,bestDistance=id,size,distance
   end
  end
  if best then d.orePickupId=best;d.pickupAt=nil;d.oreDock=nil;d.oreYaw=nil;reserved[best]=true;pickups[best].courier=d end
 end
end
function scene.courierDeliveryGoal(d,p)
 local depot=scene.converter or scene.packStation
 local destination=scene.runStart and scene.packStation.Position or (logistics and logistics:storagePosition(p) or depot.Position)
 local offset=Feel.formation(d.slot,#p.drones)
 if offset.Magnitude>6 then offset=offset.Unit*6 end
 return destination+offset+Vector3.yAxis*d.flightHeight
end
function scene.flyCourierPickup(d,dt,at)
 d.pos,d.velocity=Workshop.courierSwoop(d.oreDock,d.oreYaw,d.oreEntryOffset,d.oreEntryVelocity,
  (at or now)-d.pickupAt,d.oreApproachTime,d.oreReturnTurn)
 d.yaw=Feel.approachYaw(d.yaw,Feel.flightYaw(d.pos,d.pos,d.velocity,d.yaw),dt)
 d.goal=d.oreReturnGoal;d.intentGoal=d.goal
end
function scene.collectGroundCargo(d,p,hr,dt)
 local profile=data(p)
 d.deliveryRequested=now>=(d.oreSeatUntil or 0) and scene.emptierReady(d,profile)
 local id=d.orePickupId
 local drop=id and pickups[id]
 if d.oreSeatUntil then
  if now<d.oreSeatUntil then
   scene.flyCourierPickup(d,dt);d.state='Pickup';return true
  end
  -- Hand the solver the exact exit position and tangent. Integrate only the
  -- part of this tick after the exit so no time is spent twice at the seam.
  local remaining=math.clamp(now-d.oreSeatUntil,0,dt)
  scene.flyCourierPickup(d,dt-remaining,d.oreSeatUntil)
  dt=remaining
  d.oreSeatUntil=nil;d.oreDock=nil;d.oreYaw=nil;d.pickupAt=nil
 end
 if d.deliveryRequested then
  -- Keep the climb's momentum while the server seals the sale manifest.
  d.state='Deliver';move(d,scene.courierDeliveryGoal(d,p),dt);return true
 end
 if not id or not scene.emptierCanCollect(p,drop,id,hr) then
  d.orePickupId=nil;d.pickupAt=nil;d.oreDock=nil;d.oreYaw=nil
  return false
 end
 local position=Vector3.new(drop.x,drop.y,drop.z)
 local claw=Pro.droneCargoUnits(profile,d.id)+1
 local x,y,z,gripYaw=Workshop.courierClawOffset(claw)
 local yaw=d.oreYaw
 if not yaw then
  local delta=position-d.pos
  if delta.X^2+delta.Z^2>1 then yaw=Feel.levelYaw(d.pos,position,d.yaw)
  else yaw=Feel.levelYaw(position,scene.packStation.Position,d.yaw) end
 end
 local gem=Vector3.new(position.X,drop.floor-.22+drop.part.Size.Y*.5,position.Z)
 local hookOffset=CFrame.Angles(0,yaw,0):PointToWorldSpace(Vector3.new(x,-Workshop.COURIER_HOOK_DROP,z))
 local dock=d.oreDock or gem-hookOffset
 if not d.oreDock then
  local ignore={pickupFolder,droneFolder,hr.Parent}
  local entryVelocity=d.velocity or Vector3.zero
  local offset=d.pos-dock
  local approachTime=Workshop.courierApproachTime(offset)
  local deliveryGoal=scene.courierDeliveryGoal(d,p)
  local turn=Workshop.courierReturnTurn(dock,yaw,deliveryGoal)
  local duration=approachTime+Workshop.courierReturnDuration(turn)
  local previous=d.pos
  local samples=math.clamp(math.ceil(duration*5),6,40)
  for i=1,samples do
   local nextPosition=Workshop.courierSwoop(dock,yaw,offset,entryVelocity,duration*i/samples,approachTime,turn)
   if not los(previous,nextPosition,d.model,ignore,true,true) then
    d.oreBlockedId=id;d.pickupRetryAt=now+1.25;d.orePickupId=nil;d.oreYaw=nil;p.nextEmptierPlan=nil
    return false
   end
   previous=nextPosition
  end
  if not los(dock,gem,d.model,ignore,true,true) then
   d.oreBlockedId=id;d.pickupRetryAt=now+1.25;d.orePickupId=nil;d.oreYaw=nil;p.nextEmptierPlan=nil
   return false
  end
  d.oreDock=dock;d.oreYaw=yaw;d.oreEntryOffset=offset;d.oreEntryVelocity=entryVelocity
  d.oreApproachTime=approachTime;d.oreReturnTurn=turn;d.oreReturnGoal=deliveryGoal;d.pickupAt=now;d.oreHookPoint=gem
  d.lastMoveFormation=false;d.descentOrigin=nil
  drop.part:SetAttribute('CourierDocking',d.id)
  drop.part:SetAttribute('CourierDockYaw',yaw+gripYaw)
 end
 local age=now-d.pickupAt
 d.state='Pickup'
 scene.flyCourierPickup(d,dt)
 if age<d.oreApproachTime then return true end
 local clawCenter=dock+hookOffset
 if (clawCenter-gem).Magnitude>.8 or not los(dock,gem,d.model,{pickupFolder,droneFolder,hr.Parent},true,true) then
  d.oreBlockedId=id;d.pickupRetryAt=now+1.25;d.orePickupId=nil;d.oreDock=nil;d.oreYaw=nil;d.pickupAt=nil
  p.nextEmptierPlan=nil;return false
 end
 if Pro.loadGroundCargo(profile,d.id,drop.material,drop.units,Workshop.emptierBatch(profile)) then
  d.oreSeatUntil=d.pickupAt+d.oreApproachTime+Workshop.courierReturnDuration(d.oreReturnTurn)
  d.oreLoadedId=id;d.oreLoadedMaterial=drop.material;d.oreLoadedVisualAt=now
  d.deliveryRequested=false
  drop.part:SetAttribute('Units',0)
  drop.part:SetAttribute('CourierCollected',true)
  drop.part:SetAttribute('CourierDroneId',d.id)
  drop.part:SetAttribute('CollectedPosition',Vector3.new(position.X,drop.floor-.22+drop.part.Size.Y*.5,position.Z))
  drop.part:SetAttribute('CollectedAt',now)
  drop.part.Transparency=1;Debris:AddItem(drop.part,.35);pickups[id]=nil
  p.dirty=true;p.publishDirty=true
 end
 if not d.oreSeatUntil then d.pickupAt=nil;d.oreDock=nil;d.oreYaw=nil end
 d.orePickupId=nil;p.nextEmptierPlan=nil
 return true
end
-- Dig field (owner, Nov 23: "the entire map is now a dig cube ... only
-- spawning chunks when they are needed"). The flat ground outside the hub is
-- tiled into cube-sized chunks (DigCube.FIELD); chunk (0,0) is the Plot 1
-- cube. A chunk is built (from the world seed and its grid coordinates) and
-- simulated only while a player or a digging drone is near it; untouched
-- chunks are dropped again when everyone has left. Its rock is rendered only
-- once a drone starts on it: then the ground plates give way over its square
-- (scene.digGroundUpdate) and its rock tops sit flush at DigCube.GROUND.
-- Each chunk is the old single cube's state (origin, cube, ops, claims,
-- gems, geodes, carve queue, blocks...) under DigField.C<i>_<j>; its cut ops
-- replicate there as Ops1..N/OpCount. scene.dig is the pinned Plot 1 chunk.
-- Walk onto the field and the crew digs craters around you; tap a cell to
-- move the crater there. Stone cells just break; ore cells drop a gem.
do
local DigCube=Config.DigCube
local FIELD=DigCube.FIELD
local OPS_PER_ATTRIBUTE=64
do
 local folder=root:FindFirstChild('DigField') or Instance.new('Folder')
 folder.Name='DigField'
 local random=Random.new()
 local worldSeed=random:NextInteger(1,2000000000)
 folder:SetAttribute('WorldSeed',worldSeed);folder:SetAttribute('ChunkSize',DigCube.WIDTH)
 -- This server's biomes (every server its own; clients make the same from WorldSeed).
 DigCube.useBiomes(worldSeed)
 -- (Dec 8: the zones' teleport pads stand in the biomes just made, DigCube.placePads:
 -- build the pads again now that they have their places.)
 if scene.skyHub then local ok,err=pcall(Shops.SkyStation.mount,DigCube,scene.map);if not ok then warn('[SkyStation] '..tostring(err)) end end
 folder:SetAttribute('FieldX0',FIELD.X0);folder:SetAttribute('FieldZ0',FIELD.Z0)
 folder.Parent=root
 local template=Instance.new('Part');template.Name='DigGem';template.Size=Vector3.new(1,1,1)
 scene.digField={folder=folder,worldSeed=worldSeed,random=random,template=template,chunks={},count=0,
  stats={jobs=0,calls=0,lags={},fails=0,at=0},dust={},dustAt=0,dirty=false,gemSerial=0,blocked={},loadAt=0,
  perf={loads=0,drops=0,heals=0,renders=0,buildTime=0,builds=0,maxBuild=0}}
 -- Collision groups for the clients' loose rubble: it lands on an invisible
 -- floor at the bottom of each hole and touches nothing else (players, the
 -- rock still being carved).
 pcall(function()
  local physics=game:GetService('PhysicsService')
  for _,name in ipairs({'DigRubble','DigRubbleFloor'}) do
   if not physics:IsCollisionGroupRegistered(name) then physics:RegisterCollisionGroup(name) end
  end
  physics:CollisionGroupSetCollidable('DigRubble','Default',false)
  physics:CollisionGroupSetCollidable('DigRubbleFloor','Default',false)
  physics:CollisionGroupSetCollidable('DigRubble','DigRubbleFloor',true)
  physics:CollisionGroupSetCollidable('DigRubble','DigRubble',true)
  -- Owner, Nov 23: debris should go further and use physics, so it lands on
  -- the real rock (pit walls, terraces, the surface) instead of sinking into
  -- it. The dig rock is its own group: everything still collides with it as
  -- with Default (players, drones), and so does the rubble now.
  if not physics:IsCollisionGroupRegistered('DigRock') then physics:RegisterCollisionGroup('DigRock') end
  physics:CollisionGroupSetCollidable('DigRubble','DigRock',true)
  physics:CollisionGroupSetCollidable('DigRubbleFloor','DigRock',false)
  -- A thrown piece on its way up passes through everything (it arcs out of
  -- the hole); falling, the client moves it back to DigRubble.
  if not physics:IsCollisionGroupRegistered('DigRubbleFresh') then physics:RegisterCollisionGroup('DigRubbleFresh') end
  for _,other in ipairs({'Default','DigRock','DigRubble','DigRubbleFloor','DigRubbleFresh'}) do
   physics:CollisionGroupSetCollidable('DigRubbleFresh',other,false)
  end
 end)
 local function rockGroup(d: Instance)
  if d:IsA('BasePart') and d.CollisionGroup=='Default' and d.Name~='DigCrackFloor' then
   pcall(function() d.CollisionGroup='DigRock' end)
  end
 end
 pcall(function()
  for _,d in ipairs(folder:GetDescendants()) do rockGroup(d) end
  folder.DescendantAdded:Connect(rockGroup)
 end)
end
-- Never dug: the hub (SimpleFlatTestMap, or a HubPad, or DigCube.FIELD.HUB
-- around the origin) and the old field beds still standing on the ground
-- (they go when the chunked field replaces them). Pinned chunks always dig.
do
 local F=scene.digField
 -- Axis-aligned footprints (the hub, beds and ground slabs are not turned).
 local function box(cf,size,margin)
  local c,h=cf.Position,size*.5
  table.insert(F.blocked,{c.X-h.X-margin,c.Z-h.Z-margin,c.X+h.X+margin,c.Z+h.Z+margin})
 end
 local hub=scene.map and scene.map:FindFirstChild('SimpleFlatTestMap')
 local pad=scene.map and scene.map:FindFirstChild('HubPad',true)
 -- The hub is round (owner, Nov 26: "i want the central area to be a
 -- circle"): a cylinder HubPad blocks a circle {x,z,r} two studs wider.
 -- Since Dec 3 the hub is the sky station (DigCube.STATION): nothing of it
 -- is on the ground, so only the extraction pads are kept from digging.
 if DigCube.HUB_GROUND_R<=0 then
  for _,e in ipairs(DigCube.EXTRACT.sites) do table.insert(F.blocked,{e[1],e[2],DigCube.EXTRACT.clear}) end
  table.insert(F.blocked,{DigCube.SELL.x,DigCube.SELL.z,DigCube.SELL.clear})
  table.insert(F.blocked,{0,0,DigCube.LANDING.r})
 elseif pad and pad:IsA('Part') and pad.Shape==Enum.PartType.Cylinder then
  table.insert(F.blocked,{pad.Position.X,pad.Position.Z,math.min(pad.Size.Y,pad.Size.Z)*.5+2})
 elseif hub and hub:IsA('Model') then
  local ok,cf,size=pcall(function() return hub:GetBoundingBox() end)
  if ok then box(cf,size,2) else box(CFrame.new(),Vector3.new(FIELD.HUB*2,1,FIELD.HUB*2),0) end
 elseif pad and pad:IsA('BasePart') then box(pad.CFrame,pad.Size,2)
 else box(CFrame.new(),Vector3.new(FIELD.HUB*2,1,FIELD.HUB*2),0) end
 -- The plots are never dug (owner, Nov 27: "no more digging in plots,
 -- plots just hold player stuff like vehicles and deco later. make it so you
 -- have to mine elsewhere"; from Nov 26 they dug). The whole hub ground, pad,
 -- plots and the walkways between them, is one circle DigCube.HUB_GROUND_R
 -- round the origin; the field starts where it ends.
 if DigCube.HUB_GROUND_R>0 then table.insert(F.blocked,{0,0,DigCube.HUB_GROUND_R}) end
 for _,f in ipairs(scene.fields or {}) do
  if f.part and f.part:IsA('BasePart') then box(f.part.CFrame,f.part.Size,4) end
 end
 -- Landmarks (Map.Landmarks, DigCube.LANDMARKS): each moves from its
 -- authored spot to this server's site in a biome of its kind. One with no
 -- site this server is put away. Their footprints dig like any ground: the
 -- models reach DigCube.LANDMARK_ROOT under it (owner, Dec 6).
 local marks=scene.map and scene.map:FindFirstChild('Landmarks')
 -- A copy (`model` names another landmark: the Diamond islands) is cloned
 -- from that model before anything moves, and is only made if it has a site.
 local copies={}
 for _,l in ipairs(DigCube.LANDMARKS or {}) do
  local src=l.model and l.model~=l.name and marks and marks:FindFirstChild(l.model)
  if src and src:IsA('Model') and DigCube.landmarkMove(l.name) then
   local c=src:Clone();c.Name=l.name;copies[l.name]=c
  end
 end
 for name,c in pairs(copies) do c.Parent=marks end
 for _,l in ipairs(DigCube.LANDMARKS or {}) do
  local m=marks and marks:FindFirstChild(l.name)
  if m and m:IsA('Model') then
   local move=DigCube.landmarkMove(l.name)
   if move then m:PivotTo(move*m:GetPivot()) else m.Parent=game:GetService('ServerStorage') end
  end
 end
 local run=scene.map and scene.map:FindFirstChild('CrystalRun')
 local flat=run and run:FindFirstChild('FlatGround')
 if flat and flat:IsA('BasePart') then box(flat.CFrame,flat.Size,0) end
 -- Ore spires (OreSpires: a cluster of giant ore crystals in each ore
 -- biome, drawn by the clients): the rock under each is never dug, so it
 -- stands on its own pillar as pits open round it. Kept apart from
 -- `blocked`: standing beside one is still being on the field.
 F.spires=Config.OreSpires.rects(DigCube)
 -- The rock folk float over a small square that is never dug (their
 -- perch, Shops.RockFolk), so as pits open round one you can still walk
 -- up to it and talk.
 for _,site in ipairs(Shops.RockFolk.sites(DigCube,Config.OreSpires.sites(DigCube))) do table.insert(F.spires,site.perch) end
 -- Marble playthings out in the biomes (owner, Dec 8; Shops.Playthings):
 -- swing sets and a ball to kick at a broken goal, clear of the spires.
 if scene.map then
  local spires=F.spires
  local ok,made=pcall(Shops.Playthings.serve,{parent=scene.map,D=DigCube,drones=function() return drones end,avoid=function(x,z)
   for _,r in ipairs(spires) do
    if x>r[1]-Shops.Playthings.CLEAR and x<r[3]+Shops.Playthings.CLEAR and z>r[2]-Shops.Playthings.CLEAR and z<r[4]+Shops.Playthings.CLEAR then return true end
   end
   return false
  end})
  if not ok then warn('[Playthings] '..tostring(made))
  else
   -- (A ball's spot is never dug, like a spire's: one sent home never drops into a pit.)
   for _,h in ipairs(made.homes) do table.insert(spires,{h[1]-3,h[2]-3,h[1]+3,h[2]+3}) end
  end
 end
end
function scene.digPinned(i,j)
 for _,p in ipairs(FIELD.PINNED) do if p[1]==i and p[2]==j then return true end end
 return false
end
-- Only chunks off the field are blocked whole (owner, Nov 23: mine
-- anywhere). In a chunk that reaches the hub or an old bed, just the cells
-- under it are fixed (DigCube.markFixed); the rest digs.
function scene.digBlocked(i,j)
 if scene.digPinned(i,j) then return false end
 if not DigCube.inField(i,j) then return true end
 -- (The Far Lands are never dug: a chunk wholly in them is not part of the field.)
 local x0,z0=DigCube.chunkCorner(i,j)
 local W=DigCube.WIDTH
 return DigCube.farAt(x0,z0) and DigCube.farAt(x0+W,z0) and DigCube.farAt(x0,z0+W) and DigCube.farAt(x0+W,z0+W) and DigCube.farAt(x0+W*.5,z0+W*.5)
end
-- Inside a never-dug area by more than `inset` studs (the hub, a bed).
function scene.digInBlocked(x,z,inset)
 for _,r in ipairs(scene.digField.blocked) do
  if #r==3 then
   if (x-r[1])^2+(z-r[2])^2<(r[3]-inset)^2 and r[3]>inset then return true end
  elseif x>r[1]+inset and x<r[3]-inset and z>r[2]+inset and z<r[4]-inset then return true end
 end
 return false
end
-- The never-dug rects reaching a chunk, in its local coordinates (the hub,
-- old beds and the ore spires' footprints).
function scene.digFixedRects(ch)
 local out={}
 local W=DigCube.WIDTH
 for _,list in ipairs({scene.digField.blocked,scene.digField.spires or {}}) do
  for _,r in ipairs(list) do
   if #r==3 then
    local cx,cz=r[1]-ch.origin.X,r[2]-ch.origin.Z
    if cx+r[3]>0 and cx-r[3]<W and cz+r[3]>0 and cz-r[3]<W then table.insert(out,{cx,cz,r[3]}) end
   else
    local x0,z0,x1,z1=r[1]-ch.origin.X,r[2]-ch.origin.Z,r[3]-ch.origin.X,r[4]-ch.origin.Z
    if x1>0 and x0<W and z1>0 and z0<W then table.insert(out,{x0,z0,x1,z1}) end
   end
  end
 end
 return out
end
-- Ground: the authored plates (Fields.Baseplate and Map.PlotPit.Ground*)
-- are cut around every rendered chunk, and the old pit's shaft walls and
-- floor become per-chunk walls (where a neighbor has no rock) and floors.
-- Each plate's pieces are clones of it, so look and texture carry on; a
-- piece keeps its texture tiling in world position (OffsetStuds).
do
 local F=scene.digField
 local ground={plates={},skirt=nil,floor=nil}
 F.ground=ground
 local archive=Instance.new('Folder');archive.Name='DigFieldGround'
 archive:SetAttribute('Reason','Authored ground plates and pit walls; the dig field cuts clones of them')
 archive.Parent=game:GetService('ServerStorage')
 ground.archive=archive
 local function plate(part)
  if not part or not part:IsA('BasePart') then return end
  local h=part.Size*.5
  local x,z=part.Position.X,part.Position.Z
  table.insert(ground.plates,{template=part,parent=part.Parent,lo=Vector2.new(x-h.X,z-h.Z),hi=Vector2.new(x+h.X,z+h.Z),pieces={},y=part.Position.Y,thick=part.Size.Y})
 end
 local fields=root:FindFirstChild('Fields')
 plate(fields and fields:FindFirstChild('Baseplate'))
 local pit=scene.map and scene.map:FindFirstChild('PlotPit')
 if pit then
  for _,name in ipairs({'GroundWest','GroundEast','GroundNorth','GroundSouth'}) do plate(pit:FindFirstChild(name)) end
  local wall=pit:FindFirstChild('ShaftNorth');local floor=pit:FindFirstChild('ShaftFloor')
  if wall and wall:IsA('BasePart') then ground.skirt=wall end
  if floor and floor:IsA('BasePart') then ground.floor=floor end
 end
 -- The map is wider than the authored plates (owner, Dec 4: "make the map 60%
 -- bigger"; they cover -700..700): the rest, out to DigCube.GROUND_HALF, is laid
 -- here as copies of the first plate, none over 2,000 studs a side. Past them the
 -- Far Lands run on (owner: "have it extend forever"): plain dust slabs 4,096 out,
 -- level with the ground's skin, nothing on them.
 if ground.plates[1] then
  local base=ground.plates[1]
  local lo,hi=base.lo,base.hi
  for _,pl in ipairs(ground.plates) do
   lo=Vector2.new(math.min(lo.X,pl.lo.X),math.min(lo.Y,pl.lo.Y));hi=Vector2.new(math.max(hi.X,pl.hi.X),math.max(hi.Y,pl.hi.Y))
  end
  -- the frame between square `a` (half-size) and rect lo..hi, cut into tiles
  local function frame(H,ilo,ihi,each)
   local strips={{-H,-H,ilo.X,H},{ihi.X,-H,H,H},{ilo.X,-H,ihi.X,ilo.Y},{ilo.X,ihi.Y,ihi.X,H}}
   for _,r in ipairs(strips) do
    local w,d=r[3]-r[1],r[4]-r[2]
    if w>.5 and d>.5 then
     local nx,nz=math.ceil(w/2000),math.ceil(d/2000)
     for a=0,nx-1 do for b=0,nz-1 do
      each(r[1]+w*a/nx,r[2]+d*b/nz,r[1]+w*(a+1)/nx,r[2]+d*(b+1)/nz)
     end end
    end
   end
  end
  local H=DigCube.GROUND_HALF
  local made=0
  frame(H,lo,hi,function(x0,z0,x1,z1)
   local part=base.template:Clone()
   part.Anchored=true;part.Size=Vector3.new(x1-x0,base.template.Size.Y,z1-z0)
   part.CFrame=CFrame.new((x0+x1)*.5,base.y,(z0+z1)*.5)
   part:SetAttribute('WidePlate',true)
   part.Parent=base.parent
   plate(part);made+=1
  end)
  local far=Instance.new('Folder');far.Name='FarLands'
  local c=DigCube.BIOME_COLORS[DigCube.BIOME_FAR][3]
  local top=DigCube.GROUND+DigCube.SKIN_LIFT
  frame(4096,Vector2.new(-H,-H),Vector2.new(H,H),function(x0,z0,x1,z1)
   local part=Instance.new('Part');part.Name='FarGround';part.Anchored=true;part.CanCollide=true;part.CanTouch=false;part.CastShadow=false
   part.Material=Enum.Material.SmoothPlastic;part.Color=Color3.fromRGB(c[1],c[2],c[3])
   part.TopSurface=Enum.SurfaceType.Smooth;part.BottomSurface=Enum.SurfaceType.Smooth
   part.Size=Vector3.new(x1-x0,8,z1-z0);part.CFrame=CFrame.new((x0+x1)*.5,top-4,(z0+z1)*.5)
   part.Parent=far
  end)
  far.Parent=scene.map or root
 end
 -- Each plate starts as one piece: itself, in place (nothing moves until a chunk renders).
 for _,pl in ipairs(ground.plates) do
  pl.pieces[1]={part=pl.template,lo=pl.lo,hi=pl.hi,original=true}
 end
 if pit then
  for _,name in ipairs({'ShaftNorth','ShaftSouth','ShaftEast','ShaftWest','ShaftFloor'}) do
   local part=pit:FindFirstChild(name)
   if part then part.Parent=archive end
  end
 end
 ground.plateTop=DigCube.GROUND
 ground.plateThick=ground.plates[1] and ground.plates[1].thick or 1
 -- The ground's biomes are parts laid on the plates (scene.biomeGround,
 -- below); the plates themselves are plain, a soft sand under them.
 if DigCube.GROUND_GRADIENT then
  for _,pl in ipairs(ground.plates) do
   local part=pl.template
   local old=part:FindFirstChild('GroundMesh')
   if old then old:Destroy() end
   part.Material=Enum.Material.SmoothPlastic
   local c=DigCube.BIOME_COLORS[3][1]
   part.Color=Color3.fromRGB(c[1],c[2],c[3])
  end
 end
 -- The top layer looks like this ground (owner, Nov 23: loaded chunks must
 -- look the same, not turn blue). Clients read TopColor for their rubble.
 local look=ground.plates[1] and ground.plates[1].template
 if look and look.Color and look.Color.R then
  DigCube.TOP_LOOK={color={look.Color.R*255,look.Color.G*255,look.Color.B*255}}
  F.folder:SetAttribute('TopColor',look.Color)
 end
end
-- A plate's texture tiling origin (world corner and authored offsets).
local function tilingOf(pl)
 if not pl.tiling then
  pl.tiling={lo=pl.lo,offU=0,offV=0}
  for _,t in ipairs(pl.template:GetChildren()) do
   if t:IsA('Texture') and t.Face==Enum.NormalId.Top then pl.tiling.offU=t.OffsetStudsU;pl.tiling.offV=t.OffsetStudsV;break end
  end
 end
 return pl.tiling
end
-- The ground plate at world x,z (the first one when none covers it).
function scene.digTopPlate(x,z)
 local plates=scene.digField.ground.plates
 for _,pl in ipairs(plates) do
  if x>=pl.lo.X and x<=pl.hi.X and z>=pl.lo.Y and z<=pl.hi.Y then return pl end
 end
 return plates[1]
end
-- Rectangles of [lo,hi] minus the squares (each {x0,z0,x1,z1}); x slabs,
-- then vertically merged.
local function subtractSquares(lo,hi,squares)
 local xs={lo.X,hi.X}
 local inside={}
 for _,s in ipairs(squares) do
  if s[3]>lo.X and s[1]<hi.X and s[4]>lo.Y and s[2]<hi.Y then
   table.insert(inside,s)
   if s[1]>lo.X and s[1]<hi.X then table.insert(xs,s[1]) end
   if s[3]>lo.X and s[3]<hi.X then table.insert(xs,s[3]) end
  end
 end
 if #inside==0 then return {{lo.X,lo.Y,hi.X,hi.Y}} end
 table.sort(xs)
 local out={}
 local open={} -- key z0..z1 -> rect being extended along x
 for k=1,#xs-1 do
  local a,b=xs[k],xs[k+1]
  if b-a>1e-6 then
   local mid=(a+b)*.5
   local cuts={}
   for _,s in ipairs(inside) do if s[1]<mid and s[3]>mid then table.insert(cuts,{math.max(lo.Y,s[2]),math.min(hi.Y,s[4])}) end end
   table.sort(cuts,function(p,q) return p[1]<q[1] end)
   local spans={}
   local z=lo.Y
   for _,c in ipairs(cuts) do
    if c[1]>z+1e-6 then table.insert(spans,{z,c[1]}) end
    z=math.max(z,c[2])
   end
   if hi.Y>z+1e-6 then table.insert(spans,{z,hi.Y}) end
   local nextOpen={}
   for _,sp in ipairs(spans) do
    local key=string.format('%.4f:%.4f',sp[1],sp[2])
    local r=open[key]
    if r then r[3]=b else r={a,sp[1],b,sp[2]};table.insert(out,r) end
    nextOpen[key]=r
   end
   open=nextOpen
  end
 end
 return out
end
scene.digSubtractSquares=subtractSquares
local function alignTextures(part,lo,origin)
 for _,t in ipairs(part:GetChildren()) do
  if t:IsA('Texture') and t.Name=='GroundMesh' then
   -- A Top texture starts at the face's +x,+z corner and runs toward -x,-z
   -- (OffsetStuds adds along it): pin the image's first pixel to the
   -- field's +x,+z corner wherever this piece sits.
   local span=DigCube.GROUND_HALF*2
   local hi=part.Position+part.Size*.5
   t.OffsetStudsU=(DigCube.GROUND_HALF-hi.X)%span
   t.OffsetStudsV=(DigCube.GROUND_HALF-hi.Z)%span
  elseif origin and t:IsA('Texture') and t.Face==Enum.NormalId.Top then
   local u,v=t.StudsPerTileU,t.StudsPerTileV
   if u>0 and v>0 then
    t.OffsetStudsU=(origin.offU+(lo.X-origin.lo.X))%u
    t.OffsetStudsV=(origin.offV+(lo.Y-origin.lo.Y))%v
   end
  end
 end
end
-- Re-cut every plate around the rendered chunks. New pieces are placed
-- before old ones go, and unchanged pieces stay, so nobody drops through.
function scene.digGroundUpdate(extra)
 local F=scene.digField;local ground=F.ground
 -- Everything retired here waits on every client for everything made here
 -- (and `extra`, a chunk's new rock) to arrive (scene.rockSwap).
 local old,new={},table.clone(extra or {})
 local squares={}
 for _,ch in pairs(F.chunks) do
  if ch.rendered then
   local x0,z0=ch.origin.X,ch.origin.Z
   table.insert(squares,{x0,z0,x0+DigCube.WIDTH,z0+DigCube.WIDTH})
  end
 end
 for _,pl in ipairs(ground.plates) do
  tilingOf(pl)
  local want=subtractSquares(pl.lo,pl.hi,squares)
  local keep,made={},{}
  local function same(piece,r) return math.abs(piece.lo.X-r[1])<1e-4 and math.abs(piece.lo.Y-r[2])<1e-4 and math.abs(piece.hi.X-r[3])<1e-4 and math.abs(piece.hi.Y-r[4])<1e-4 end
  for _,r in ipairs(want) do
   local found=nil
   for _,piece in ipairs(pl.pieces) do if not keep[piece] and same(piece,r) then found=piece;break end end
   if found then keep[found]=true;table.insert(made,found)
   elseif same({lo=pl.lo,hi=pl.hi},r) then
    -- Nothing cut out of this plate any more: the authored plate itself comes back.
    pl.template.Parent=pl.parent
    table.insert(new,pl.template)
    table.insert(made,{part=pl.template,lo=pl.lo,hi=pl.hi,original=true})
   else
    local lo,hi=Vector2.new(r[1],r[2]),Vector2.new(r[3],r[4])
    local part=pl.template:Clone()
    part.Anchored=true -- (owner, Nov 27: new pieces must never move; anchored before they are in the world)
    part.Name=pl.template.Name
    part.Size=Vector3.new(hi.X-lo.X,pl.template.Size.Y,hi.Y-lo.Y)
    part.CFrame=CFrame.new((lo.X+hi.X)*.5,pl.y,(lo.Y+hi.Y)*.5)
    alignTextures(part,lo,pl.tiling)
    part:SetAttribute('DigFieldPiece',true)
    part.Parent=pl.parent
    table.insert(new,part)
    table.insert(made,{part=part,lo=lo,hi=hi})
   end
  end
  -- Old pieces stay drawn a moment (owner, Nov 26: "the flashign is still
  -- there"; seen in a muted Play: when a chunk first rendered, the plate
  -- under the next biome went before its new pieces drew on the client,
  -- and the sky showed through the ground for a frame or more). They stop
  -- colliding at once and sink a hair under the new ground
  -- (scene.retireRockPart); the authored plate leaves a stand-in copy.
  for _,piece in ipairs(pl.pieces) do
   if not keep[piece] and not (piece.original and made[1] and made[1].original) then
    if piece.original then
     local ghost=piece.part:Clone()
     ghost.Anchored=true
     for _,child in ipairs(ghost:GetChildren()) do if not child:IsA('Texture') then child:Destroy() end end
     ghost.Parent=piece.part.Parent
     piece.part.Parent=ground.archive
     table.insert(old,ghost)
    else table.insert(old,piece.part) end
   end
  end
  pl.pieces=made
 end
 -- (The biome slabs lying on the plates are no longer touched here: see
 -- scene.biomeGround.)
 return scene.rockSwap(old,new)
end
-- The biome ground (owner, Nov 26: "NO VORONOI GIANT TEXTURE PLEASE. IT
-- SHOULD BE COLORED IN GAME WITH PARTS"): each biome region (DigCube
-- biomePoly) is a thin slab of wedges in its colour lying on the plates,
-- its top just above theirs, one patch at a time (DigCube.biomePatches).
-- Built once at startup and never rebuilt (owner, Nov 28: "fix the
-- persisting issue of visual glitches when first mining. every time, there
-- is either a flash, disruption, z fighting"). Seen in a muted Play: the
-- first hit in fresh ground rendered its chunk, and every region that chunk
-- touched was torn down and laid again in chunk-grid pieces (the client
-- saw about 1,900 parts added and 1,200 removed at once, and 4,200 and
-- 3,200 more when the next chunk rendered a second later). Thin dark lines ran over the whole landscape and patches changed
-- colour while that replicated. Now each wedge carries its patch
-- (BiomeK, BiomePatch) and every client hides the patches over a rendered
-- chunk itself, in one frame, once that chunk's rock has arrived there, and
-- draws the rest of those patches locally (Presentation.RockGhost.ground).
-- (The jagged triangles over the plots were the hub green and the plot grey
-- drawn at one height, groundPieces dropping the plots' lift; not this
-- offset. Kept small: a column's skin stands this much over a dug neighbour.)
local SKIN_TOP,SKIN_THICK=DigCube.GROUND+DigCube.SKIN_LIFT,DigCube.SKIN_THICK
local function skinSlab(poly,color,parent,list,lift,reflect,thick)
 if #poly<3 then return end
 local top=SKIN_TOP+(lift or 0)
 for _,w in ipairs(DigCube.polyWedges(poly,top-(thick or SKIN_THICK),top)) do
  local p=Instance.new('WedgePart');p.Name='BiomeGround';p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
  p.CastShadow=false;p.Material=Enum.Material.SmoothPlastic;p.Color=color;p.Reflectance=reflect or 0
  p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  p.Size=Vector3.new(w.size[1],w.size[2],w.size[3])
  p.CFrame=CFrame.fromMatrix(Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
   Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
  DigCube.groundLook(p,DigCube.groundKind(w.pos[1],w.pos[3])) -- glass, salt, wood ground
  p.Parent=parent
  table.insert(list,p)
 end
end
scene.biomeSlab=skinSlab
function scene.biomeGround()
 if not DigCube.GROUND_GRADIENT or not DigCube.BIOME_SEEDS then return end
 local F=scene.digField
 if F.biomeSkin then return end
 local folder=Instance.new('Folder');folder.Name='BiomeGround';folder.Parent=F.folder.Parent
 local skin={folder=folder};F.biomeSkin=skin
 for k,seed in ipairs(DigCube.BIOME_SEEDS) do
  local patches=DigCube.biomePatches(k)
  local sheen=DigCube.BIOMES[seed[3]].reflect or 0 -- the Diamond biome shines a little
  -- One folder per region, filled before it goes in the world (one write
  -- each, not 18,000).
  local region=Instance.new('Folder');region.Name='R'..k
  for n,pt in ipairs(patches) do
   local parts={}
   skinSlab(pt.poly,Color3.fromRGB(pt.color[1],pt.color[2],pt.color[3]),region,parts,pt.lift,sheen)
   for _,p in ipairs(parts) do p:SetAttribute('BiomeK',k);p:SetAttribute('BiomePatch',n) end
  end
  region.Parent=folder
 end
end
-- The whole map at once at startup (before any chunk renders).
task.defer(scene.biomeGround)
-- The round hub's top (owner, Nov 26 it was a lawn; Nov 27: "radial plots
-- should be grey, as should the entire circular base"): a thin grey
-- disc over the authored HubPad, DigCube.HUB_COLOR, same footprint, no collision or query, so
-- everything standing on the pad stays where it is. The authored pad and
-- its rim (now the dirt edge) are unchanged in Edit.
task.defer(function()
 local pad=scene.map and scene.map:FindFirstChild('HubPad',true)
 -- (none in the sky: the deck is authored, Map.SkyStation, round the hole)
 if Config.DigCube.HUB_GROUND_R<=0 then return end
 if not (pad and pad:IsA('Part') and pad.Shape==Enum.PartType.Cylinder) or pad.Parent:FindFirstChild('HubLawn') then return end
 local lawn=Instance.new('Part');lawn.Name='HubLawn';lawn.Shape=Enum.PartType.Cylinder
 lawn.Anchored=true;lawn.CanCollide=false;lawn.CanQuery=false;lawn.CanTouch=false;lawn.CastShadow=false
 lawn.Material=Enum.Material.SmoothPlastic;lawn.Color=Color3.fromRGB(table.unpack(DigCube.HUB_COLOR))
 lawn.Size=Vector3.new(.06,pad.Size.Y-.4,pad.Size.Z-.4)
 lawn.CFrame=pad.CFrame+Vector3.new(0,pad.Size.X*.5+.03,0)
 lawn.Parent=pad.Parent
 local rim=pad.Parent:FindFirstChild('HubRim')
 if rim and rim:IsA('BasePart') then rim.Color=Color3.fromRGB(136,138,142) end -- a darker grey edge
end)
-- Walls where a rendered chunk meets ground with no rock under it (a
-- neighbor not rendered), and a floor under every rendered chunk: the old
-- pit's shaft walls and floor, per chunk.
local SIDES={{1,0},{-1,0},{0,1},{0,-1}}
function scene.digSkirts(ch)
 local F=scene.digField;local ground=F.ground
 ch.skirts=ch.skirts or {}
 local W=DigCube.WIDTH
 local bottom=ch.origin.Y
 -- The top tucks into the ground plate (hidden), and the wall stands a hair
 -- outside the chunk so its face never shares a plane with a plate's cut edge.
 local top=ground.plateTop-.05
 for k,side in ipairs(SIDES) do
  local other=F.chunks[DigCube.chunkKey(ch.i+side[1],ch.j+side[2])]
  local need=ch.rendered and not (other and other.rendered)
  local skirt=ch.skirts[k]
  if need and not skirt then
   local part
   if ground.skirt then part=ground.skirt:Clone() else
    part=Instance.new('Part');part.Anchored=true;part.CanTouch=false;part.CastShadow=false
    part.Material=Enum.Material.Slate;part.Color=Color3.fromRGB(86,82,104)
   end
   part.Name='DigSkirt'
   local h=top-(bottom-4)
   local cx,cz=ch.origin.X+W*.5,ch.origin.Z+W*.5
   if side[1]~=0 then
    part.Size=Vector3.new(2,h,W+4)
    part.CFrame=CFrame.new(cx+side[1]*(W*.5+1.02),bottom-4+h*.5,cz)
   else
    part.Size=Vector3.new(W+4,h,2)
    part.CFrame=CFrame.new(cx,bottom-4+h*.5,cz+side[2]*(W*.5+1.02))
   end
   part.Parent=ch.holder
   ch.skirts[k]=part
  elseif not need and skirt then
   skirt:Destroy();ch.skirts[k]=nil
  end
 end
 if ch.rendered and not ch.floor then
  -- Owner, Nov 23: "make it so you dont fall through, its just the ground":
  -- the floor's top is the bottom of the rock (it used to stay at the old
  -- authored shaft floor, about 40 studs down, a drop under a shallow field)
  -- and it looks like the ground plate, so digging out the last layer
  -- leaves plain ground. It is never dug.
  local look=ground.plates[1] and ground.plates[1].template
  local part
  if look then part=look:Clone()
   for _,child in ipairs(part:GetChildren()) do if not child:IsA('Texture') then child:Destroy() end end
  elseif ground.floor then part=ground.floor:Clone() else
   part=Instance.new('Part');part.Anchored=true;part.CanTouch=false;part.CastShadow=false
   part.Material=Enum.Material.Slate;part.Color=Color3.fromRGB(70,66,86);part.Size=Vector3.new(1,2,1)
  end
  part.Name='DigFloor';part.Anchored=true;part.CanCollide=true
  local thick=4
  part.Size=Vector3.new(W,thick,W)
  part.CFrame=CFrame.new(ch.origin.X+W*.5,bottom-thick*.5,ch.origin.Z+W*.5)
  -- Keep the ground texture tiling in world position, like the plate pieces.
  if look then alignTextures(part,Vector2.new(ch.origin.X,ch.origin.Z),tilingOf(ground.plates[1])) end
  part.Parent=ch.holder;ch.floor=part
 elseif not ch.rendered and ch.floor then ch.floor:Destroy();ch.floor=nil end
end
-- A new chunk record (not built yet). Its holder replicates once built.
function scene.digNewChunk(i,j)
 local F=scene.digField
 local key=DigCube.chunkKey(i,j)
 local x0,z0=DigCube.chunkCorner(i,j)
 local holder=Instance.new('Folder');holder.Name='C'..key
 local dust=Instance.new('Folder');dust.Name='Dust';dust.Parent=holder
 local ch={key=key,i=i,j=j,pinned=scene.digPinned(i,j),origin=Vector3.new(x0,DigCube.CENTER[2],z0),holder=holder,dustFolder=dust,
  template=F.template,generation=0,recent={},random=Random.new(F.random:NextInteger(1,1000000000)),dirty=false,publishAt=0,resetAt=nil,checkAt=0,
  claimed={},ops={},published=0,pending={},csg={},blocks={},geodes={},gems={},carved={},stageParts={},hints={},brittle={},chains={},
  seenAt=now,rendered=false,ready=false}
 F.chunks[key]=ch;F.count+=1;F.perf.loads+=1
 return ch
end
-- Spread a build over frames: pause whenever this slice ran past budget
-- (a number, or a function returning one).
function scene.digYielder(budget)
 local t0=os.clock()
 return function()
  local b=type(budget)=='function' and budget() or budget
  if os.clock()-t0>b then task.wait();t0=os.clock() end
 end
end
-- Horizontal distance from a chunk to the nearest player.
function scene.digNearest(ch)
 local best=math.huge
 for _,p in pairs(profiles) do
  local hr=characterRoot(p)
  if hr then best=math.min(best,DigCube.chunkDistance(ch.i,ch.j,hr.Position.X,hr.Position.Z)) end
 end
 return best
end
function scene.digBuilder()
 local F=scene.digField
 if F.building then return end
 F.building=true
 task.spawn(function()
  while true do
   local queue=F.buildQueue or {}
   local pick,pickAt,pickD=nil,nil,math.huge
   for k=#queue,1,-1 do
    local item=queue[k]
    if item.ch.dropped or item.ch.generation~=item.generation then table.remove(queue,k)
    else
     local d=scene.digNearest(item.ch)
     if d<pickD or not pick then pick,pickAt,pickD=item,k,d end
    end
   end
   if not pick then break end
   table.remove(queue,pickAt)
   local ch=pick.ch
   local t0=os.clock()
   local ok,cube=pcall(DigCube.buildChunk,F.worldSeed,ch.i,ch.j,pick.generation,scene.digYielder(function()
    -- Someone is standing at it: build faster.
    return scene.digNearest(ch)<=DigCube.MINE_RADIUS+4 and .012 or .004
   end))
   if ok then pick.finish(cube,os.clock()-t0) else (warn or print)('[DigField] chunk '..ch.key..' build failed: '..tostring(cube)) end
  end
  F.building=false
 end)
end
-- Start a chunk over (a fresh generation of its rock): pays sealed gems to
-- owners still here, drops every job on it, builds the new cube (in the
-- background unless pinned) and publishes it. With `keepRock` false (the
-- default) a rendered chunk's rock is rebuilt whole.
function scene.digReset(ch)
 ch=ch or scene.dig
 local F=scene.digField
 scene.gemClear(ch)
 for _,g in pairs(ch.geodes) do
  local p=g.p
  if p and profiles[g.owner]==p and healthy(p) then
   local cargo=scene.digGemCargo(g.tier,g.volume)
   local profile=data(p)
   if cargo and Pro.addCargo(profile,cargo,g.count or 1,Ca.capacity(profile,previewPerks(p)))>0 then p.dirty=true;p.publishDirty=true end
  end
 end
 -- Shots in flight and every job go with the old cube.
 for _,d in pairs(drones) do
  if d.digJob and d.digJob.ch==ch then
   scene.digDropNodes(d.digJob,true);if d.breaker==d.digJob.slam then d.breaker=nil end
   d.digJob=nil;d.digCell=nil;d.digWarm=nil;d.digHoldUntil=nil;d.digLastCell=nil
  end
 end
 ch.generation+=1
 local generation=ch.generation
 ch.ready=false;ch.recent={};ch.claimed={};ch.pending={};ch.resetAt=nil;ch.dirty=false;ch.csg={};ch.deepest=1;ch.promised=1
 ch.carved={};ch.stageParts={};ch.brittle={};ch.chains={};ch.geodes={};ch.gems={}
 for owner in pairs(ch.hints) do ch.hints[owner]=nil;scene.digPublishHints(owner) end
 for i=#F.dust,1,-1 do local dust=F.dust[i];if dust.ch==ch then dust.part:Destroy();table.remove(F.dust,i) end end
 local holder=ch.holder
 for i=1,math.ceil(#ch.ops/OPS_PER_ATTRIBUTE) do holder:SetAttribute('Ops'..i,nil) end
 ch.ops={};ch.published=0
 local function finish(cube,seconds)
  if ch.generation~=generation or ch.dropped then return end
  F.perf.builds+=1;F.perf.buildTime+=seconds;F.perf.maxBuild=math.max(F.perf.maxBuild,seconds)
  ch.cube=cube
  local rects=scene.digFixedRects(ch)
  ch.fixedCount=DigCube.markFixed(cube,rects)
  -- Clients show ore veins from the seed: tell them which rock is never dug
  -- (under the hub or an old bed) so no vein shows there.
  if #rects>0 then
   local list={}
   for _,r in ipairs(rects) do
    -- (Clients read rects; a circle goes as its box, for the veins only.)
    if #r==3 then table.insert(list,string.format('%.2f,%.2f,%.2f,%.2f',r[1]-r[3],r[2]-r[3],r[1]+r[3],r[2]+r[3]))
    else table.insert(list,string.format('%.2f,%.2f,%.2f,%.2f',r[1],r[2],r[3],r[4])) end
   end
   holder:SetAttribute('Fixed',table.concat(list,';'))
  else holder:SetAttribute('Fixed',nil) end
  -- Secret gems per cell, from the server's own Random (never the public seed).
  -- (Off since the buried gems, GemNodes: every gem is a crystal in the rock.)
  ch.gems=Config.GemNodes.CELL_GEMS and DigCube.placeGems(cube,function() return ch.random:NextNumber() end) or {}
  scene.gemPlace(ch)
  holder:SetAttribute('OpCount',0)
  holder:SetAttribute('Origin',ch.origin);holder:SetAttribute('Width',DigCube.WIDTH);holder:SetAttribute('Height',cube.height)
  holder:SetAttribute('Chunk',ch.key);holder:SetAttribute('Seed',cube.seed);holder:SetAttribute('Generation',generation)
  holder:SetAttribute('Geodes','');holder:SetAttribute('Brittle','');holder:SetAttribute('Rendered',ch.rendered)
  if not holder.Parent then holder.Parent=F.folder end
  ch.ready=true
  if ch.pinned or ch.rendered then scene.digRender(ch,true) end
  for _,p in pairs(profiles) do
   local hr=characterRoot(p)
   if hr and scene.digInsideChunk(ch,hr.Position,0) then hr.CFrame=CFrame.new(hr.Position.X,ch.origin.Y+cube.height+4,hr.Position.Z) end
  end
 end
 if ch.pinned then
  local t0=os.clock()
  local cube=DigCube.buildChunk(F.worldSeed,ch.i,ch.j,generation)
  finish(cube,os.clock()-t0)
 else
  -- Queued; one builder builds the chunk nearest a player first, a few
  -- milliseconds a frame (more while a player stands within reach of it).
  F.buildQueue=F.buildQueue or {}
  table.insert(F.buildQueue,{ch=ch,generation=generation,finish=finish})
  scene.digBuilder()
 end
end
-- Render a chunk's rock (on its first job): the ground plates give way over
-- its square, its own walls and floor appear and the neighbors' walls toward
-- it go. With `rebuild`, a rendered chunk's rock is made fresh.
function scene.digRender(ch,rebuild)
 local F=scene.digField
 if not ch.ready then return end
 local was=ch.rendered
 if was and not rebuild then return end
 ch.rendered=true;ch.holder:SetAttribute('Rendered',true)
 scene.digBuildRock(ch)
 if not was then
  F.perf.renders+=1
  -- The ground over this chunk waits on every client for its new rock.
  local rock={}
  for _,v in ipairs(ch.rock:GetDescendants()) do if v:IsA('BasePart') then table.insert(rock,v) end end
  -- Each client takes the biome ground off this chunk once all of this rock
  -- (tagged Replaces=RockKey) has reached it (Presentation.RockGhost.ground).
  local key=scene.digGroundUpdate(rock)
  ch.holder:SetAttribute('RockKey',key);ch.holder:SetAttribute('RockNeed',#rock)
  scene.digSkirts(ch)
  for _,side in ipairs(SIDES) do
   local other=F.chunks[DigCube.chunkKey(ch.i+side[1],ch.j+side[2])]
   if other then scene.digSkirts(other) end
  end
 end
 -- Rock already dug next door faces this chunk's edge: show its layers there.
 for _,side in ipairs(SIDES) do
  local other=F.chunks[DigCube.chunkKey(ch.i+side[1],ch.j+side[2])]
  if other and other.rendered and other.cube and other.cube.removedCount>0 then
   local W=DigCube.WIDTH
   local lo=Vector3.new(side[1]==1 and W-1 or -1,0,side[2]==1 and W-1 or -1)
   local hi=Vector3.new(side[1]==-1 and 1 or W+1,0,side[2]==-1 and 1 or W+1)
   scene.digSplitColumns(ch,lo,hi)
  end
 end
end
-- Drop a chunk: its jobs end, sealed gems are paid, its rock and holder go,
-- the ground closes over it and the neighbors wall it off.
function scene.digDropChunk(ch)
 local F=scene.digField
 if ch.pinned then return end
 ch.dropped=true
 scene.gemClear(ch)
 for _,g in pairs(ch.geodes) do
  local p=g.p
  if p and profiles[g.owner]==p and healthy(p) then
   local cargo=scene.digGemCargo(g.tier,g.volume)
   local profile=data(p)
   if cargo and Pro.addCargo(profile,cargo,g.count or 1,Ca.capacity(profile,previewPerks(p)))>0 then p.dirty=true;p.publishDirty=true end
  end
 end
 for _,d in pairs(drones) do
  if d.digJob and d.digJob.ch==ch then
   scene.digDropNodes(d.digJob,true);if d.breaker==d.digJob.slam then d.breaker=nil end
   d.digJob=nil;d.digCell=nil;d.digWarm=nil;d.digHoldUntil=nil;d.digLastCell=nil
  end
 end
 for owner in pairs(ch.hints) do ch.hints[owner]=nil;scene.digPublishHints(owner) end
 for i=#F.dust,1,-1 do local dust=F.dust[i];if dust.ch==ch then dust.part:Destroy();table.remove(F.dust,i) end end
 F.chunks[ch.key]=nil;F.count-=1;F.perf.drops+=1
 local rendered=ch.rendered
 ch.rendered=false;ch.ready=false
 ch.holder:Destroy()
 if rendered then
  scene.digGroundUpdate()
  for _,side in ipairs(SIDES) do
   local other=F.chunks[DigCube.chunkKey(ch.i+side[1],ch.j+side[2])]
   if other then scene.digSkirts(other) end
  end
 end
end
-- Load chunks near players and digging drones; drop untouched chunks nobody
-- is near, and let dug ones nobody came back to grow back (HEAL_AFTER).
-- Claimed plots (owner, Nov 27: "each radial plot should be claimed by a
-- player and have placeholders that say like somebodys plot"). A player who
-- joins takes the first open plot (Map.PlotRing, by PlotIndex; never the
-- test plot) until they leave. The plot folder carries Owner (UserId) and
-- OwnerName, the player MA_Plot (its PlotIndex), and the board on its gate
-- reads OPEN PLOT or the owner's name. Nothing is kept in the profile: a
-- plot is yours for this visit.
function scene.plotFolders()
 local ring=scene.map and scene.map:FindFirstChild('PlotRing')
 local list={}
 for _,plot in ipairs(ring and ring:GetChildren() or {}) do
  if typeof(plot:GetAttribute('PlotIndex'))=='number' and not plot:GetAttribute('TestPlot') and plot:GetAttribute('AngleDegrees')~=180 then
   table.insert(list,plot)
  end
 end
 table.sort(list,function(a,b) return a:GetAttribute('PlotIndex')<b:GetAttribute('PlotIndex') end)
 return list
end
function scene.plotSign(plot)
 local name=plot:GetAttribute('OwnerName')
 local text=type(name)=='string' and (string.upper(name)..(name:sub(-1):lower()=='s' and "' PLOT" or "'S PLOT")) or 'OPEN PLOT'
 for _,d in ipairs(plot:GetDescendants()) do
  if d:IsA('TextLabel') and d.Name=='PlotName' then d.Text=text end
 end
end
function scene.claimPlot(p)
 if p.plot and p.plot.Parent then return p.plot end
 for _,plot in ipairs(scene.plotFolders()) do
  local owner=plot:GetAttribute('Owner')
  if owner==nil or not profiles[owner] then
   plot:SetAttribute('Owner',p.player.UserId)
   plot:SetAttribute('OwnerName',p.player.DisplayName)
   scene.plotSign(plot)
   p.plot=plot
   p.player:SetAttribute('MA_Plot',plot:GetAttribute('PlotIndex'))
   p.displaySig=nil;p.decorSig=nil;p.printSlots=nil
   return plot
  end
 end
 return nil
end
function scene.releasePlot(p)
 local plot=p.plot;p.plot=nil
 if plot and plot:GetAttribute('Owner')==p.player.UserId then
  plot:SetAttribute('Owner',nil);plot:SetAttribute('OwnerName',nil)
  scene.plotSign(plot)
  Config.PlotDisplays.clear(plot)
  local printers=plot:FindFirstChild('Printers');if printers then printers:Destroy() end
  local decor=plot:FindFirstChild('Decor');if decor then decor:Destroy() end
  p.printerCount=nil
 end
 p.displaySig=nil;p.decorSig=nil;p.printSlots=nil
 if p.player.Parent then p.player:SetAttribute('MA_Plot',nil) end
end
-- Plot displays (owner, Dec 3: "in plots there should be like displays that
-- show you which rocks and areas and stuff you have"; Config.PlotDisplays):
-- the ore shelf, the collection board, the ring table and the kindness jar,
-- rebuilt on your plot only when something on them changes.
function scene.plotDisplayStep(p)
 local plot=p.plot
 if not plot or not plot.Parent or plot:GetAttribute('Owner')~=p.player.UserId then return end
 local profile=data(p)
 local Items=Shops.Items
 local items={}
 for _,kind in ipairs(Items.ORDER) do
  local def=Items.ITEMS[kind]
  table.insert(items,{kind=kind,color=def.color,known=Items.known(profile,kind),formula=Items.sources(profile,kind)>0})
 end
 local state={ores=profile.oreBest or {},rings=p.rings or 1,mods=profile.modsSeen or 0,items=items,kindness=profile.kindness or 0}
 local PD=Config.PlotDisplays
 local sig=PD.signature(state)
 if sig==p.displaySig then return end
 -- (the plots' floor: on the sky station's deck since Dec 3)
 local floorY=Config.DigCube.HUB_GROUND_R<=0 and Config.DigCube.STATION.deck or Config.DigCube.GROUND
 if PD.show(plot,state,Config.DigCube.ORES,Config.OreMods.LIST,floorY) then p.displaySig=sig end
end
-- Tucking in (owner, Dec 3, "small kindnesses"; the game is social the way
-- Bee Swarm is: you never need anyone, others make it nicer in passing).
-- While one of your drones naps, anyone else who walks by can tuck it in:
-- it wakes at once with a full battery and a happy trill (DroneNap chirp,
-- from TuckedAt). You hear who it was; they get a pebble in the kindness
-- jar on their plot. Once a nap. Its owner never sees the prompt (Flat
-- prompts hide one whose HideFor is you).
scene.TUCK_RANGE=12
function scene.tuckPrompt(d,p)
 if d.tuckPrompt and d.tuckPrompt.Parent then return end
 local body=d.body or d.model.PrimaryPart
 if not body then return end
 local prompt=Instance.new('ProximityPrompt')
 prompt.Name='TuckIn';prompt.ActionText='Tuck in';prompt.ObjectText=p.player.DisplayName.."'s drone"
 prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
 prompt.HoldDuration=0;prompt.MaxActivationDistance=scene.TUCK_RANGE;prompt.RequiresLineOfSight=false
 prompt:SetAttribute('HideFor',p.player.UserId)
 prompt.Parent=body
 d.tuckPrompt=prompt
 prompt.Triggered:Connect(function(pl) scene.tuckIn(d,pl) end)
end
function scene.tuckDone(d)
 local prompt=d.tuckPrompt;d.tuckPrompt=nil
 if prompt then prompt:Destroy() end
end
function scene.tuckIn(d,pl)
 local owner=profiles[d.owner];local helper=profiles[pl.UserId]
 local nap=d.nap
 if drones[d.id]~=d or not owner or not helper or helper==owner or helper.player~=pl or not healthy(helper) then return end
 if not nap or nap.phase~='Sleep' or nap.tucked then return end
 local hr=characterRoot(helper)
 if not hr or (hr.Position-d.pos).Magnitude>scene.TUCK_RANGE+4 then return end
 nap.tucked=true
 scene.tuckDone(d)
 d.battery=d.stats.batteryCapacity
 d.model:SetAttribute('TuckedAt',now);d.model:SetAttribute('TuckedBy',pl.UserId)
 local profile=data(helper)
 profile.kindness=(profile.kindness or 0)+1;helper.dirty=true
 -- (With the count and the drone's name, so the same words twice still show.)
 notice(helper,'You tucked in '..owner.player.DisplayName.."'s drone · "..profile.kindness..' in your jar')
 notice(owner,pl.DisplayName..' tucked in '..tostring(d.name or 'your drone'))
 RoleEffects.Pulse(d.pos,Color3.fromRGB(255,196,56),.5,2.6,.2)
end
function scene.digFieldStep()
 local F=scene.digField
 if now<F.loadAt then return end
 F.loadAt=now+.25
 -- Players load and keep chunks; a drone at work keeps its own chunk.
 local points={}
 for _,p in pairs(profiles) do
  local hr=characterRoot(p)
  if hr then table.insert(points,hr.Position) end
  -- A marked plot keeps (and loads) its chunks while its player is away.
  if p.digPlot then
   for _,x in ipairs({p.digPlot.x0,p.digPlot.x1}) do for _,z in ipairs({p.digPlot.z0,p.digPlot.z1}) do table.insert(points,Vector3.new(x,DigCube.GROUND,z)) end end
  end
 end
 -- (A meteor on its way, or lying, loads and keeps the chunks it lands in.)
 scene.meteorPoints(points)
 for _,d in pairs(drones) do
  local job=d.digJob
  if job and job.ch and F.chunks[job.ch.key]==job.ch then job.ch.seenAt=now end
 end
 for _,pos in ipairs(points) do
  for _,c in ipairs(DigCube.chunksNear(pos.X,pos.Z,FIELD.KEEP)) do
   local key=DigCube.chunkKey(c[1],c[2])
   local ch=F.chunks[key]
   if not ch and c[3]<=FIELD.LOAD and pos.Y<DigCube.GROUND+60 and not scene.digBlocked(c[1],c[2]) then
    ch=scene.digNewChunk(c[1],c[2]);scene.digReset(ch)
   end
   if ch then ch.seenAt=now end
  end
 end
 local idle={}
 for _,ch in pairs(F.chunks) do
  if not ch.pinned then
   local away=now-ch.seenAt
   local dug=ch.cube and math.clamp(ch.cube.removedCount/FIELD.HEAL_CELLS,0,1) or 0
   local heal=FIELD.HEAL_MIN+(FIELD.HEAL_AFTER-FIELD.HEAL_MIN)*dug
   if (not ch.rendered and away>FIELD.DROP_AFTER) or (ch.rendered and away>heal) then
    if ch.rendered then F.perf.heals+=1 end
    scene.digDropChunk(ch)
   elseif away>2 then table.insert(idle,ch) end
  end
 end
 -- Memory cap: past MAX_CHUNKS, chunks nobody is near go, longest idle first.
 if F.count>FIELD.MAX_CHUNKS then
  table.sort(idle,function(a,b) if a.seenAt~=b.seenAt then return a.seenAt<b.seenAt end;return a.key<b.key end)
  for _,ch in ipairs(idle) do
   if F.count<=FIELD.MAX_CHUNKS then break end
   if ch.rendered then F.perf.heals+=1 end
   scene.digDropChunk(ch)
  end
 end
end
-- A chunk's rock: one tall column per 11-stud tile (its top is the top
-- layer's color, the only face anyone sees until it is cut). A carve splits
-- the columns it reaches into one block per layer (scene.digSplitColumns),
-- colored by depth; then each break is subtracted from the blocks it
-- reaches (its cells' prisms, Roblox CSG), in order, and the result
-- replicates to every player.
local function rockBlock(ch,x0,x1,y0,y1,z0,z1,L)
 local cube=ch.cube
 local c=DigCube.layerColor(cube,L,(x0+x1)*.5,(z0+z1)*.5)
 local part=Instance.new('Part');part.Name='RockBlock'
 -- Rock casts shadows (owner, Nov 23 night: "just shadows"): a pit's walls
 -- shade its terraces, which is what makes depth read. (They were off so a
 -- low sun would not fill every pit; DigCube.ROCK_SHADOWS=false turns them
 -- off again.)
 part.Anchored=true;part.CanTouch=false;part.CastShadow=DigCube.ROCK_SHADOWS
 -- Real rock, not plastic (owner, Nov 22): the client pieces and rubble
 -- use the same look (DigCube.rockLook) so they match.
 local rockMaterial,rockVariant=DigCube.rockLook()
 part.Material=rockMaterial;part.MaterialVariant=rockVariant;part.TopSurface=Enum.SurfaceType.Smooth;part.BottomSurface=Enum.SurfaceType.Smooth
 part.Color=Color3.fromRGB(c[1],c[2],c[3])
 part.Size=Vector3.new(x1-x0,y1-y0,z1-z0)
 part.CFrame=CFrame.new(ch.origin+Vector3.new((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5))
 -- The top layer is the ground's own look: its color, material and texture
 -- (kept in world position), so a loaded chunk looks the same as before.
 if L==1 then
  local pl=scene.digTopPlate(ch.origin.X+(x0+x1)*.5,ch.origin.Z+(z0+z1)*.5)
  if pl then
   local t=pl.template
   part.Color=t.Color;part.Material=t.Material;part.MaterialVariant=t.MaterialVariant
   for _,tex in ipairs(t:GetChildren()) do
    if tex:IsA('Texture') and tex.Face==Enum.NormalId.Top then tex:Clone().Parent=part end
   end
   alignTextures(part,Vector2.new(ch.origin.X+x0,ch.origin.Z+z0),tilingOf(pl))
   -- Biomes: the top's texture is the biome map; its sides take the
   -- biome's colour (not the plate's one colour).
   if DigCube.GROUND_GRADIENT then part.Color=Color3.fromRGB(c[1],c[2],c[3]) end
   part.Reflectance=DigCube.groundReflect(ch.origin.X+(x0+x1)*.5,ch.origin.Z+(z0+z1)*.5)
  end
 end
 -- Glass, salt or wood ground is that all the way down (DigCube.GROUNDS).
 DigCube.groundLook(part,DigCube.groundKind(ch.origin.X+(x0+x1)*.5,ch.origin.Z+(z0+z1)*.5))
 return part
end
function scene.digBuildRock(ch)
 ch=ch or scene.dig
 local cube=ch.cube
 -- A rebuilt chunk's old rock stays drawn until its new rock arrives.
 local was=ch.rock
 local rock=Instance.new('Model');rock.Name='Rock'
 ch.blocks={}
 local T=DigCube.TILE;local n=math.ceil(cube.width/T)
 for gx=0,n-1 do
  for gz=0,n-1 do
   local x0,x1=gx*T,math.min(cube.width,(gx+1)*T)
   local z0,z1=gz*T,math.min(cube.width,(gz+1)*T)
   -- A biome border across this column: its pieces in their colours on
   -- top, so the border runs on exactly as on the ground around (they stay
   -- on its top block when it splits, scene.digCutSkins).
   -- A column with no skin stands that much taller instead (topLift), so
   -- every top in the chunk is flush with the skins and the biome ground
   -- round it (owner, Nov 28, first-dig glitches: a bare top lay .03 under
   -- its skinned neighbours, and that step drew dark lines along the tiles
   -- the moment a chunk rendered).
   local pieces,lift={},0
   if DigCube.GROUND_GRADIENT then
    local o=ch.origin
    pieces=DigCube.groundPieces(o.X+x0,o.Z+z0,o.X+x1,o.Z+z1)
    -- A lifted piece (a plot) over the whole column hides the rest, and the
    -- rock is already its colour: no skin (blind playtest: the hub green
    -- showed as thin lines through the seams between plot pieces).
    -- (Together: a column often straddles two of a plot's slices.)
    local lifted,most=0,0
    for _,piece in ipairs(pieces) do
     most=math.max(most,piece.lift or 0)
     if (piece.lift or 0)>0 then
      local a,poly=0,piece.poly
      for k=1,#poly do local u,v=poly[k],poly[k%#poly+1];a+=u[1]*v[2]-v[1]*u[2] end
      lifted+=math.abs(a)*.5
     end
    end
    -- (A plot over the whole column: flush with the plot, laid a hair over
    -- the hub green that runs under it.)
    if lifted>=(x1-x0)*(z1-z0)*.999 then lift=DigCube.SKIN_LIFT+most;pieces={}
    elseif #pieces<=1 then lift=DigCube.SKIN_LIFT end
   end
   local part=rockBlock(ch,x0,x1,0,cube.height+lift,z0,z1,1)
   part.Parent=rock
   local block={part=part,lo=Vector3.new(x0,0,z0),hi=Vector3.new(x1,cube.height+lift,z1),column=true,topLift=lift}
   if DigCube.GROUND_GRADIENT then
    if #pieces>1 then
     block.skin={}
     for _,piece in ipairs(pieces) do
      -- (With its biome's sheen, like the slab it takes over from; it was
      -- matte, so a rendered chunk in the Diamond biome changed look.)
      local mx,mz=0,0
      for _,v in ipairs(piece.poly) do mx+=v[1];mz+=v[2] end
      local sheen=DigCube.groundReflect(mx/#piece.poly,mz/#piece.poly)
      -- Thin (into the rock only a hair): a cut trims it with the rock under
      -- it, and a thick skin's cut edge would share the hole wall's plane.
      scene.biomeSlab(piece.poly,Color3.fromRGB(piece.color[1],piece.color[2],piece.color[3]),rock,block.skin,piece.lift,sheen,DigCube.SKIN_LIFT+.02)
     end
    end
   end
   table.insert(ch.blocks,block)
  end
 end
 rock.Parent=ch.holder;ch.rock=rock
 if was then
  local old,new={},{}
  for _,v in ipairs(was:GetDescendants()) do if v:IsA('BasePart') then table.insert(old,v) end end
  for _,v in ipairs(rock:GetDescendants()) do if v:IsA('BasePart') then table.insert(new,v) end end
  scene.rockSwap(old,new)
  task.delay(.3,function() was:Destroy() end) -- (ROCK_RETIRE .25, declared below)
 end
end
-- Split every column reaching the local x/z box [lo,hi] into its layer blocks.
-- A rock block that has been replaced (split into layers, or carved into a
-- new union) goes a moment later, not in the same frame (owner, Nov 26:
-- "less lag when the pieces finnaly break"). Seen in a muted Play: the old
-- blocks reached the client a frame or more before their replacements drew,
-- so half the field flashed to the dark rock underneath at every break. The
-- old block stops colliding and being hit at once; only its picture stays.
local ROCK_RETIRE=.25 -- seconds a replaced block stays drawn
-- Owner, Nov 26: "when the player first starts mining, there is a flash
-- where the rocks load in ... it happens a few times and then never again
-- in that area". The first cut in a tile splits its column into layer
-- blocks that fill exactly the column's box, so for those .25 s the old
-- column's faces (top-layer colour all the way down) and the new blocks'
-- faces (each layer's colour) lay in the same planes and z-fought. The
-- retired picture then shrank a tenth of a stud about its middle; that is
-- gone again (owner, Nov 28: "every time, there is either a flash,
-- disruption, z fighting"): while a shrunk part waited alone for its
-- replacement, a 0.05-stud gap opened along every one of its edges, and the
-- ground showed thin dark lines. Retired parts keep their exact shape now;
-- each client hides the retired part, keeps an exact copy until the
-- replacement is there and only then tucks the copy behind the new faces
-- for a few frames (Presentation.RockGhost).
-- Owner, Nov 27: "when doing the first hit, an old issue where rocks would
-- flicker and sometimes reveal the skybox below is STILL happening". The
-- place streams instances (StreamingEnabled), so a chunk's new rock, its
-- layer blocks or a fresh cut can reach a client well after the .25 s the
-- old picture stays: for that gap nothing is drawn there and the sky shows
-- through the ground. Now a retired part moves to workspace.RockRetired
-- with RetireKey/RetireNeed, and each part replacing it carries the key in
-- Replaces; every client keeps its own copy of the old part until all
-- RetireNeed replacements have arrived there (Presentation.RockGhost).
local retireSerial=0
function scene.retireFolder()
 local folder=scene.rockRetired
 if folder and folder.Parent then return folder end
 folder=workspace:FindFirstChild('RockRetired')
 if not folder then folder=Instance.new('Folder');folder.Name='RockRetired';folder.Parent=workspace end
 scene.rockRetired=folder
 return folder
end
function scene.retireRockPart(part,key,need)
 if not part or not part.Parent then return end
 part.CanCollide=false;part.CanQuery=false;part.CanTouch=false;part.Name='RockRetired'
 if key and need and need>0 then
  part:SetAttribute('RetireKey',key);part:SetAttribute('RetireNeed',need)
  part.Parent=scene.retireFolder()
 end
 Debris:AddItem(part,ROCK_RETIRE)
end
-- Retire `old` parts in favour of `new` ones (see above).
function scene.rockSwap(old,new)
 retireSerial+=1
 local key=tostring(retireSerial)
 local need=0
 for _,part in ipairs(new) do
  if typeof(part)=='Instance' and part:IsA('BasePart') and part.Parent then
   -- (Every part made for the dig is anchored before it is parented; this
   -- only guards a template that was not: owner, Nov 27, "the new parts
   -- jump. make sure they are anchored to start".)
   if not part.Anchored then part.Anchored=true end
   need+=1
   local had=part:GetAttribute('Replaces')
   part:SetAttribute('Replaces',type(had)=='string' and had~='' and had..','..key or key)
  end
 end
 for _,part in ipairs(old) do scene.retireRockPart(part,key,need) end
 return key,need
end
function scene.digSplitColumns(ch,lo,hi)
 local cube=ch.cube
 if not cube or not ch.rock then return 0 end
 local split=0
 for i=#ch.blocks,1,-1 do
  local b=ch.blocks[i]
  if b.column and b.hi.X>lo.X and b.lo.X<hi.X and b.hi.Z>lo.Z and b.lo.Z<hi.Z then
   table.remove(ch.blocks,i);split+=1
   local old,new={b.part},{}
   -- The column's biome skins stay, on its top block (scene.digCutSkins).
   local skin=b.skin;b.skin=nil
   for _,layer in ipairs(cube.layers) do
    -- (The top block keeps the column's topLift: flush with its neighbours.)
    local y1=layer.y1+(layer.index==1 and b.topLift or 0)
    local part=rockBlock(ch,b.lo.X,b.hi.X,layer.y0,y1,b.lo.Z,b.hi.Z,layer.index)
    part.Parent=ch.rock
    table.insert(new,part)
    local rec={part=part,lo=Vector3.new(b.lo.X,layer.y0,b.lo.Z),hi=Vector3.new(b.hi.X,y1,b.hi.Z)}
    if layer.index==1 and skin then rec.skin=skin;skin=nil end
    table.insert(ch.blocks,rec)
   end
   if skin then for _,part in ipairs(skin) do table.insert(old,part) end end
   scene.rockSwap(old,new)
  end
 end
 return split
end
-- A carve reaching within a stud of a chunk edge opens the next chunk's
-- side too: split its columns there so its layers show.
function scene.digSplitNeighbors(ch,lo,hi)
 local F=scene.digField;local W=DigCube.WIDTH
 for _,side in ipairs(SIDES) do
  local near=(side[1]==1 and hi.X>=W-1) or (side[1]==-1 and lo.X<=1) or (side[2]==1 and hi.Z>=W-1) or (side[2]==-1 and lo.Z<=1)
  if near then
   local other=F.chunks[DigCube.chunkKey(ch.i+side[1],ch.j+side[2])]
   if other and other.rendered then
    local shift=Vector3.new(side[1]*W,0,side[2]*W)
    scene.digSplitColumns(other,lo-shift-Vector3.new(1,0,1),hi-shift+Vector3.new(1,0,1))
   end
  end
 end
end
-- Biome skins ride on a column's top block once it splits, and each cut
-- through that block trims them with the same shapes, in the same swap
-- (owner, Nov 28: "every time, there is either a flash, disruption, z
-- fighting"). They used to go with the column at its first cut, and the
-- part of its tile lying in another patch changed colour where you dug.
-- The skins this cut touches go into `old`, their trimmed pieces into `new`
-- (not parented: digCarve parents and swaps them with the block).
function scene.digCutSkins(dig,block,ids,stageParts,wedgesFor,old,new)
 local cube=dig.cube;local o=dig.origin
 local top=cube.height-.01
 for k=#block.skin,1,-1 do
  local s=block.skin[k]
  if not s.Parent then table.remove(block.skin,k)
  else
   -- Its footprint (a wedge or an earlier cut of one), cube-local.
   local cf,h=s.CFrame,s.Size*.5
   local e=Vector3.new(math.abs(cf.XVector.X)*h.X+math.abs(cf.YVector.X)*h.Y+math.abs(cf.ZVector.X)*h.Z,0,
    math.abs(cf.XVector.Z)*h.X+math.abs(cf.YVector.Z)*h.Y+math.abs(cf.ZVector.Z)*h.Z)
   local lo,hi=cf.Position-o-e,cf.Position-o+e
   local negatives={}
   for _,sp in ipairs(stageParts) do
    if sp.hi.Y>=top and hi.X>sp.lo.X-.5 and lo.X<sp.hi.X+.5 and hi.Z>sp.lo.Z-.5 and lo.Z<sp.hi.Z+.5 then
     for _,w in ipairs(sp.wedges) do table.insert(negatives,w) end
    end
   end
   for _,id in ipairs(ids) do
    local c=cube.cells[id]
    if c.y1>=top and hi.X>c.minX-.5 and lo.X<c.maxX+.5 and hi.Z>c.minZ-.5 and lo.Z<c.maxZ+.5 then
     for _,w in ipairs(wedgesFor(id)) do table.insert(negatives,w) end
    end
   end
   if #negatives>0 then
    scene.digField.stats.calls+=1
    local ok,result=pcall(function() return s:SubtractAsync(negatives,Enum.CollisionFidelity.Box,Enum.RenderFidelity.Precise) end)
    if dig.dropped then if ok and result then result:Destroy() end;return end
    table.insert(old,s)
    if ok and result then
     result.Anchored=true;result.CanCollide=false;result.CanQuery=false;result.CanTouch=false;result.CastShadow=false
     result.UsePartColor=true;result.Color=s.Color;result.Material=s.Material;result.Reflectance=s.Reflectance;result.Name='BiomeGround'
     result.Transparency=s.Transparency;if s:GetAttribute('GlassT') then result:SetAttribute('GlassT',s:GetAttribute('GlassT')) end
     table.insert(new,result);block.skin[k]=result
    else
     -- Nothing left of it (or the cut failed: it goes rather than float).
     table.remove(block.skin,k)
    end
   end
  end
 end
end
-- Subtract broken cells from the blocks they reach. A job may hold the cells
-- of several chunks (everything queued while the last carve ran), and each
-- block is cut once with only the cells that touch it.
function scene.digCarve(job)
 local dig=job.ch or scene.dig;local cube=dig.cube;local o=dig.origin;local F=scene.digField
 if job.generation~=dig.generation or dig.dropped or not dig.rock then return end
 local made,wedges={},{}
 local function wedgesFor(id)
  local list=wedges[id]
  if list then return list end
  list={}
  for _,w in ipairs(DigCube.prismWedges(cube,{id})) do
   local p=Instance.new('WedgePart');p.Anchored=true;p.CanCollide=false
   p.Size=Vector3.new(w.size[1],w.size[2],w.size[3])
   p.CFrame=CFrame.fromMatrix(o+Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
    Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
   table.insert(list,p);table.insert(made,p)
  end
  wedges[id]=list
  return list
 end
 local rebuilt={}
 -- Nested-stage shapes: wedges per part, with their bounds.
 local stageParts={}
 for _,part in ipairs(job.parts or {}) do
  local lo,hi=Vector3.new(math.huge,part.y0,math.huge),Vector3.new(-math.huge,part.y1,-math.huge)
  for _,v in ipairs(part.poly) do lo=Vector3.new(math.min(lo.X,v[1]),lo.Y,math.min(lo.Z,v[2]));hi=Vector3.new(math.max(hi.X,v[1]),hi.Y,math.max(hi.Z,v[2])) end
  local list={}
  for _,w in ipairs(DigCube.partWedges(cube,{part})) do
   local p=Instance.new('WedgePart');p.Anchored=true;p.CanCollide=false
   p.Size=Vector3.new(w.size[1],w.size[2],w.size[3])
   p.CFrame=CFrame.fromMatrix(o+Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
    Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
   table.insert(list,p);table.insert(made,p)
  end
  table.insert(stageParts,{lo=lo,hi=hi,wedges=list})
 end
 -- Columns this pass reaches (with the same half-stud reach as below) come
 -- apart into their layer blocks first, and so do a neighbor chunk's when
 -- the cut opens its side.
 do
  local x0,z0,x1,z1=math.huge,math.huge,-math.huge,-math.huge
  for _,id in ipairs(job.ids) do
   local c=cube.cells[id]
   x0=math.min(x0,c.minX);z0=math.min(z0,c.minZ);x1=math.max(x1,c.maxX);z1=math.max(z1,c.maxZ)
  end
  for _,sp in ipairs(stageParts) do
   x0=math.min(x0,sp.lo.X);z0=math.min(z0,sp.lo.Z);x1=math.max(x1,sp.hi.X);z1=math.max(z1,sp.hi.Z)
  end
  if x0<=x1 then
   local lo,hi=Vector3.new(x0-.5,0,z0-.5),Vector3.new(x1+.5,0,z1+.5)
   scene.digSplitColumns(dig,lo,hi);scene.digSplitNeighbors(dig,lo,hi)
  end
 end
 for i=#dig.blocks,1,-1 do
  local block=dig.blocks[i]
  local negatives={}
  for _,sp in ipairs(stageParts) do
   if block.hi.X>sp.lo.X-.5 and block.lo.X<sp.hi.X+.5 and block.hi.Y>sp.lo.Y+.05 and block.lo.Y<sp.hi.Y-.05
    and block.hi.Z>sp.lo.Z-.5 and block.lo.Z<sp.hi.Z+.5 then
    for _,w in ipairs(sp.wedges) do table.insert(negatives,w) end
   end
  end
  for _,id in ipairs(job.ids) do
   local c=cube.cells[id]
   if block.hi.X>c.minX-.5 and block.lo.X<c.maxX+.5 and block.hi.Y>c.y0+.05 and block.lo.Y<c.y1-.05
    and block.hi.Z>c.minZ-.5 and block.lo.Z<c.maxZ+.5 then
    for _,w in ipairs(wedgesFor(id)) do table.insert(negatives,w) end
   end
  end
  if #negatives>0 then
   F.stats.calls+=1
   local ok,result=pcall(function()
    return block.part:SubtractAsync(negatives,Enum.CollisionFidelity.PreciseConvexDecomposition,Enum.RenderFidelity.Precise)
   end)
   if job.generation~=dig.generation or dig.dropped then
    if ok and result then result:Destroy() end
    break
   end
   if not ok and not string.find(tostring(result),'empty') then F.stats.fails+=1 end
   if ok and result then
    result.Anchored=true;result.CanTouch=false;result.CastShadow=DigCube.ROCK_SHADOWS;result.UsePartColor=true;result.Color=block.part.Color
    result.Material=block.part.Material;result.MaterialVariant=block.part.MaterialVariant;result.Name='RockBlock'
    result.Transparency=block.part.Transparency;result.Reflectance=block.part.Reflectance
    if block.part:GetAttribute('GlassT') then result:SetAttribute('GlassT',block.part:GetAttribute('GlassT')) end
    for _,tex in ipairs(block.part:GetChildren()) do if tex:IsA('Texture') then tex:Clone().Parent=result end end
    -- A cut can shrink the block's box: pin the biome map to the world again.
    alignTextures(result,Vector2.zero,nil)
    local old,new={block.part},{result}
    if block.skin then
     scene.digCutSkins(dig,block,job.ids,stageParts,wedgesFor,old,new)
     if job.generation~=dig.generation or dig.dropped then
      for _,part in ipairs(new) do part:Destroy() end
      break
     end
    end
    -- (Parented and tagged in one step, nothing yielding between: each
    -- client counts these as they arrive, RockGhost.)
    for _,part in ipairs(new) do part.Parent=dig.rock end
    scene.rockSwap(old,new);block.part=result
   elseif (ok and not result) or (not ok and string.find(tostring(result),'empty')) then
    -- Nothing left of the block. SubtractAsync now returns nil with no error
    -- for an empty result; that used to count as a failed cut, and the
    -- rebuild's last resort put a plain box of rock back over the dug space:
    -- the floating rocks (owner, Nov 22; Studio log: "carve failed ... nil").
    block.part:Destroy();table.remove(dig.blocks,i)
    if block.skin then for _,part in ipairs(block.skin) do part:Destroy() end;block.skin=nil end
   else
    -- A failed cut used to leave the whole block standing while its cells
    -- counted as dug, so the crew dug under it: floating layered slabs
    -- (owner, Nov 22). Rebuild it from a fresh box instead.
    table.remove(dig.blocks,i)
    dig.lastCarveError=tostring(result)
    -- The old block (and any skins on it) stays drawn until the rebuilt rock
    -- has arrived (it was destroyed first: a hole for a moment).
    local old,new={block.part},{}
    if block.skin then for _,part in ipairs(block.skin) do table.insert(old,part) end;block.skin=nil end
    for _,b in ipairs(scene.digRebuildBlock(block,stageParts,0,dig)) do table.insert(rebuilt,b);table.insert(new,b.part) end
    scene.rockSwap(old,new)
   end
  end
 end
 for _,b in ipairs(rebuilt) do table.insert(dig.blocks,b) end
 for _,p in ipairs(made) do p:Destroy() end
 -- Latency from the first queued break to its cut being in the world.
 if job.queuedAt then F.stats.jobs+=1;table.insert(F.stats.lags,os.clock()-job.queuedAt) end
end
-- A block region as a fresh box minus every dug cell (and this pass's stage
-- shapes) that reaches it, at default fidelity (simpler, sturdier than
-- cutting an already much-cut part again). If that fails too, the region is
-- split in four and each quarter rebuilt; a quarter that still fails keeps a
-- plain box only if its middle is rock that has not been dug.
local REBUILD_DEPTH=2
function scene.digRebuildBlock(block,stageParts,depth,dig)
 dig=dig or scene.dig
 local cube=dig.cube;local o=dig.origin
 local color,material=block.part.Color,block.part.Material
 local lo,hi=block.lo,block.hi
 -- (The visible block of a first rebuild is retired by the caller, digCarve.)
 if depth>0 then block.part:Destroy() end
 dig.carveFailures=(dig.carveFailures or 0)+1
 if dig.carveFailures<=20 then (warn or print)('[DigCube] carve failed; rebuilding block '..tostring(lo)..' (depth '..depth..'): '..string.sub(dig.lastCarveError or '?',1,160)) end
 local box=Instance.new('Part');box.Name='RockBlock'
 box.Anchored=true;box.CanTouch=false;box.CastShadow=DigCube.ROCK_SHADOWS
 box.Material=material;box.MaterialVariant=block.part.MaterialVariant;box.Color=color;box.TopSurface=Enum.SurfaceType.Smooth;box.BottomSurface=Enum.SurfaceType.Smooth
 box.Size=hi-lo;box.CFrame=CFrame.new(o+(lo+hi)*.5)
 local negatives={}
 local function add(w)
  local p=Instance.new('WedgePart');p.Anchored=true;p.CanCollide=false
  p.Size=Vector3.new(w.size[1],w.size[2],w.size[3])
  p.CFrame=CFrame.fromMatrix(o+Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
   Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
  table.insert(negatives,p)
 end
 -- Every dug cell, every cell carved ahead of its break, and every stage pit
 -- of a chunk not yet broken (dig.stageParts), so a rebuild never refills them.
 for pass=1,2 do
  for id in pairs(pass==1 and cube.removed or dig.carved) do
   local c=cube.cells[id]
   if (pass==1 or not cube.removed[id]) and hi.X>c.minX-.5 and lo.X<c.maxX+.5 and hi.Y>c.y0+.05 and lo.Y<c.y1-.05 and hi.Z>c.minZ-.5 and lo.Z<c.maxZ+.5 then
    for _,w in ipairs(DigCube.prismWedges(cube,{id})) do add(w) end
   end
  end
 end
 for _,entry in ipairs(dig.stageParts) do
  for _,part in ipairs(entry.parts) do
   local x0,x1,z0,z1=math.huge,-math.huge,math.huge,-math.huge
   for _,v in ipairs(part.poly) do x0=math.min(x0,v[1]);x1=math.max(x1,v[1]);z0=math.min(z0,v[2]);z1=math.max(z1,v[2]) end
   if hi.X>x0-.5 and lo.X<x1+.5 and hi.Y>part.y0+.05 and lo.Y<part.y1-.05 and hi.Z>z0-.5 and lo.Z<z1+.5 then
    for _,w in ipairs(DigCube.partWedges(cube,{part})) do add(w) end
   end
  end
 end
 -- (This pass's stage shapes are already in dig.stageParts above.)
 local ok,result=true,nil
 if #negatives>0 then
  scene.digField.stats.calls+=1
  -- The CSG API needs the part inside the DataModel; an unparented box made
  -- every rebuild fail. ServerStorage keeps it out of view while it is cut.
  box.Parent=game:GetService('ServerStorage')
  ok,result=pcall(function() return box:SubtractAsync(negatives,Enum.CollisionFidelity.Default,Enum.RenderFidelity.Automatic) end)
  if not ok then dig.lastCarveError=tostring(result) end
 end
 for _,p in ipairs(negatives) do p:Destroy() end
 if ok and #negatives==0 then box.Parent=dig.rock;return {{part=box,lo=lo,hi=hi}} end
 if ok and result then
  box:Destroy()
  result.Anchored=true;result.CanTouch=false;result.CastShadow=DigCube.ROCK_SHADOWS;result.UsePartColor=true;result.Color=color
  result.Material=material;result.Name='RockBlock';result.Parent=dig.rock
  return {{part=result,lo=lo,hi=hi}}
 end
 if (ok and not result) or (not ok and string.find(tostring(result),'empty')) then box:Destroy();return {} end
 local size=hi-lo
 if depth<REBUILD_DEPTH and math.max(size.X,size.Z)>2 then
  box:Destroy()
  local out={}
  local mx,mz=(lo.X+hi.X)*.5,(lo.Z+hi.Z)*.5
  for _,q in ipairs({{lo.X,mx,lo.Z,mz},{mx,hi.X,lo.Z,mz},{lo.X,mx,mz,hi.Z},{mx,hi.X,mz,hi.Z}}) do
   local piece=Instance.new('Part');piece.Color=color;piece.Material=material
   local sub={part=piece,lo=Vector3.new(q[1],lo.Y,q[3]),hi=Vector3.new(q[2],hi.Y,q[4])}
   for _,b in ipairs(scene.digRebuildBlock(sub,stageParts,depth+1,dig)) do table.insert(out,b) end
  end
  dig.carveFailures-=4 -- the quarters are not failures of their own
  return out
 end
 -- Last resort: no box (it covered dug and carved-ahead cells and floated
 -- there, owner Nov 22). Build only the rock still there: the whole prism of
 -- every cell left whose middle is in this region, from plain wedges.
 box:Destroy()
 local out={}
 for id,c in ipairs(cube.cells) do
  if not cube.removed[id] and not dig.carved[id] and c.cx>=lo.X and c.cx<hi.X and c.cz>=lo.Z and c.cz<hi.Z and (c.y0+c.y1)*.5>=lo.Y and (c.y0+c.y1)*.5<=hi.Y then
   local col=DigCube.layerColor(cube,c.layer,c.cx,c.cz)
   for _,w in ipairs(DigCube.polyWedges(c.poly,c.y0,c.y1)) do
    local p=Instance.new('WedgePart');p.Name='RockBlock';p.Anchored=true;p.CanTouch=false;p.CastShadow=DigCube.ROCK_SHADOWS
    p.Material=material;p.MaterialVariant=block.part.MaterialVariant;p.Color=Color3.fromRGB(col[1],col[2],col[3])
    p.Size=Vector3.new(w.size[1],w.size[2],w.size[3])
    p.CFrame=CFrame.fromMatrix(o+Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
     Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
    p.Parent=dig.rock
    -- Each wedge is its own small block, so later cuts subtract from it too.
    table.insert(out,{part=p,lo=Vector3.new(c.minX,c.y0,c.minZ),hi=Vector3.new(c.maxX,c.y1,c.maxZ)})
   end
  end
 end
 return out
end
-- Drain the carve queue in order; the worker starts when a chunk is queued.
function scene.digCarveLoop(dig)
 dig=dig or scene.dig
 if dig.carving or #dig.csg==0 then return end
 dig.carving=true
 task.spawn(function()
  while #dig.csg>0 do
   -- Take everything queued for this cube in one pass: pieces break often,
   -- and one cut per block keeps the rock in step with the breaks.
   local job={ch=dig,generation=dig.csg[1].generation,ids={},parts={},queuedAt=dig.csg[1].queuedAt}
   while #dig.csg>0 and dig.csg[1].generation==job.generation do
    local item=table.remove(dig.csg,1)
    job.queuedAt=math.min(job.queuedAt or math.huge,item.queuedAt or math.huge)
    for _,id in ipairs(item.ids) do table.insert(job.ids,id) end
    for _,part in ipairs(item.parts or {}) do table.insert(job.parts,part) end
   end
   local ok,err=pcall(scene.digCarve,job)
   if not ok and not dig.carveWarned then dig.carveWarned=true;(warn or print)('[DigCube] carve failed: '..tostring(err)) end
  end
  dig.carving=false
 end)
end
-- The rock surface below a point (the carved rock of any chunk, or the ground).
function scene.digFloorAt(x,z,fromY)
 local include={}
 for _,ch in pairs(scene.digField.chunks) do if ch.rock then table.insert(include,ch.rock) end end
 for _,pl in ipairs(scene.digField.ground.plates) do for _,piece in ipairs(pl.pieces) do if piece.part.Parent then table.insert(include,piece.part) end end end
 local base=workspace:FindFirstChild('Baseplate');if base then table.insert(include,base) end
 if #include==0 or not RaycastParams then return nil end
 local query=RaycastParams.new();query.FilterType=Enum.RaycastFilterType.Include;query.FilterDescendantsInstances=include
 local hit=workspace:Raycast(Vector3.new(x,fromY,z),Vector3.new(0,-(fromY-DigCube.CENTER[2]+20),0),query)
 return hit and hit.Position.Y
end
-- The field's own surface at world x,z: the rock left in a rendered chunk
-- (exact from its cube, ahead of the carving), the ground elsewhere on the
-- field, nil over the hub or off the field.
function scene.digSurface(x,z)
 local i,j=DigCube.chunkAt(x,z)
 local ch=scene.digField.chunks[DigCube.chunkKey(i,j)]
 if ch and ch.ready and ch.rendered then
  local top=DigCube.surfaceAt(ch.cube,x-ch.origin.X,z-ch.origin.Z)
  if top then return ch.origin.Y+top end
 end
 if not scene.digBlocked(i,j) and not scene.digInBlocked(x,z,0) then return DigCube.GROUND end
 return nil
end
function scene.digInsideChunk(ch,position,margin)
 if not ch.cube then return false end
 local l=position-ch.origin
 return l.X>=-margin and l.X<=DigCube.WIDTH+margin and l.Z>=-margin and l.Z<=DigCube.WIDTH+margin and l.Y>=-2 and l.Y<=ch.cube.height+margin
end
-- Over (or within `margin` of) a diggable part of the field.
function scene.digInside(position,margin)
 local h=position.Y-DigCube.CENTER[2]
 if h<-2 or h>DigCube.HEIGHT+margin then return false end
 if scene.digInBlocked(position.X,position.Z,margin) then return false end
 for _,c in ipairs(DigCube.chunksNear(position.X,position.Z,margin)) do
  if not scene.digBlocked(c[1],c[2]) then return true end
 end
 return false
end
-- On the field, in a pit, or standing right next to it (the hub is not).
function scene.digActive(p)
 local hr=characterRoot(p)
 if not hr then return false end
 local h=hr.Position.Y-DigCube.CENTER[2]
 if h<-3 or h>DigCube.HEIGHT+16 then return false end
 -- In the hub (or on an old bed) more than 4 studs from open field: not digging.
 if scene.digInBlocked(hr.Position.X,hr.Position.Z,4) then return false end
 for _,c in ipairs(DigCube.chunksNear(hr.Position.X,hr.Position.Z,4)) do
  if not scene.digBlocked(c[1],c[2]) then return true end
 end
 return false
end
function scene.digRelease(p)
 for _,d in ipairs(p.drones) do
  scene.digDrop(d);d.digging=false;d.digHoldUntil=nil
  local s=d.state
  if s=='Mine' or s=='Warmup' or s=='Travel' or s=='SpecialMine' or string.sub(s,1,7)=='Breaker' then d.state='Follow';d.mining=false end
 end
 -- You walked off: they think about it, "!", then follow.
 scene.alertCrew(p,scene.ALERT.THINK)
end
-- "!" and thinking (owner, Nov 29: "when you first mark a plot, drones should
-- get an exclamation mark above them signifying they understood the prompt.
-- when you walk away, they should start thinking for a bit, then
-- exclamation mark, then they start following you. any time they have
-- exclamation mark the drone should not be accelerating, so use it decently
-- sparingly"). Drawn by DroneStatus from ThinkUntil, AlertFrom and
-- AlertUntil; the drone is held where it is (scene.alertHold) until both
-- are over. SHOW: how long "!" stays; STAGGER: one drone after another;
-- THINK: how long each one thinks first (a range, so they don't all
-- decide on the same frame).
scene.ALERT={SHOW=.6,STAGGER=.08,THINK={.7,1.3}}
function scene.alertCrew(p,think)
 local A=scene.ALERT
 local i=0
 for _,d in ipairs(p.drones) do
  if d.hp>0 and not d.nap and DroneRoles.isWorker(d.role) then
   local start=now+i*A.STAGGER
   i+=1
   if think then d.thinkUntil=start+think[1]+math.random()*(think[2]-think[1]);start=d.thinkUntil else d.thinkUntil=nil end
   d.alertFrom=start;d.alertUntil=start+A.SHOW
   d.thinkPosition=d.pos;d.digDirty=true
  end
 end
end
-- Held still while it thinks or shows "!". True while held.
function scene.alertHold(d,dt)
 if now>=math.max(d.thinkUntil or 0,d.alertUntil or 0) then return false end
 d.thinkPosition=d.thinkPosition or d.pos
 if d.state~='Thinking' then d.state='Thinking';d.digDirty=true end
 d.mining=false
 move(d,d.thinkPosition,dt)
 return true
end
-- Destroy a job's shot records (MiningShot) that never made contact; with
-- `all`, every one (a new cube).
function scene.digDropNodes(job,all)
 for _,node in ipairs(job.nodes or {}) do
  if node.Parent and (all or not node:GetAttribute('ContactAt')) then node:Destroy() end
 end
 job.nodes={};job.node=nil
end
-- Forget a drone's chunk, its cell claims and its uncontacted shots. A
-- committed job (its cells already carved ahead) is finished, never dropped.
function scene.digDrop(d)
 local job=d.digJob;local dig=job and job.ch or scene.dig
 if job then
  for _,id in ipairs(job.ids) do if dig.claimed[id]==d.id then dig.claimed[id]=nil end end
  scene.digDropNodes(job,false)
 end
 -- A stage carved ahead always breaks: its pit is already open.
 if job and not job.broken and (job.stageAhead or 0)>job.stage and profiles[d.owner] then
  local whole=true
  for _,id in ipairs(job.ids) do if dig.cube.removed[id] then whole=false;break end end
  if whole then scene.digChip(job,d,profiles[d.owner]) end
 end
 d.digJob=nil;d.digCell=nil;d.digWarm=nil;d.digProgress=nil;d.digWarmFor=nil;d.breaker=nil
 if d.digging then d.warmAt=nil end
 if job and job.committed and not job.broken then scene.digBreak(job,d,profiles[d.owner]) end
end
-- A brittle cell (Frostbite) takes .6 of its HP for every drone.
function scene.digHpMul(id,ch)
 local t=(ch or scene.dig).brittle[id]
 return t and t>now and DigCube.STYLES.Frostbite.brittle.mul or 1
end
function scene.digColor(style)
 return Color3.fromRGB(style.color[1],style.color[2],style.color[3])
end
-- Pick a seed cell the way this drone's role digs (DigCube.STYLES: pick),
-- then its shape (size): a chunk grown around the seed, one small cell, a
-- Gridcutter line or a volley cluster. Brittle cells draw every drone; a
-- role with hintBias prefers the cells its owner's Needler found gems near.
-- Every built field chunk within reach of the player is a candidate: each
-- draws its own weighted cell (DigCube.pick) and one chunk wins in
-- proportion to its total weight, the same draw as one big cube, so a crew
-- at a chunk border digs on both sides. The winning chunk renders its rock
-- if this is its first job.
-- Piles of p's rock lying, not yet vacuumed (counted at most twice a second).
function scene.rubbleLying(p)
 if now<(p.lyingAt or 0) then return p.lyingN or 0 end
 local n=0
 for _,dust in ipairs(scene.digField and scene.digField.dust or {}) do
  if dust.p==p and (dust.units or 0)>0 and not dust.retired and dust.expires>now+DigCube.RUBBLE_SHRINK+.5 then n+=1 end
 end
 p.lyingAt=now+.5;p.lyingN=n
 return n
end
function scene.digPick(d,p)
 local F=scene.digField
 local style=DigCube.style(d.role)
 local hr=characterRoot(p)
 if not hr then return nil end
 -- (Enough of your rock lying unvacuumed: the crew waits. DigCube.RUBBLE_WAIT.)
 if scene.rubbleLying(p)>=DigCube.RUBBLE_WAIT then return nil end
 -- Drones only cut near their player: a tapped spot steers the crater only
 -- when it is within reach, so walking is how you move the dig.
 local point=hr.Position
 local tapped=p.digFocus and now<(p.digFocusUntil or 0) and p.digFocus
 if tapped and Vector3.new(tapped.X-point.X,0,tapped.Z-point.Z).Magnitude<=DigCube.MINE_RADIUS then point=tapped end
 -- A marked plot (DigCube.PLOT): the crew digs that rectangle out, from its
 -- middle, wherever the player is. Without one it does not dig (only=true).
 local plot=p.digPlot
 if DigCube.PLOT.only and not plot then return nil end
 local reach=DigCube.MINE_RADIUS
 local from=hr.Position
 if plot then
  point=Vector3.new(plot.cx,point.Y,plot.cz);from=point
  reach=math.sqrt((plot.x1-plot.x0)^2+(plot.z1-plot.z0)^2)*.5
 end
 -- Every live claim on the field, as a world point (crews spread out across borders too).
 local claims={}
 local candidates={}
 local building=false
 for _,c in ipairs(DigCube.chunksNear(from.X,from.Z,reach)) do
  local ch=F.chunks[DigCube.chunkKey(c[1],c[2])]
  if ch and ch.ready and not scene.digBlocked(c[1],c[2]) then table.insert(candidates,ch)
  elseif not scene.digBlocked(c[1],c[2]) then building=true end
 end
 if #candidates==0 then
  if plot then scene.digPlotIdle(p,plot,building) end
  return nil
 end
 for _,ch in pairs(F.chunks) do
  for id,droneId in pairs(ch.claimed) do
   local worker=drones[droneId]
   local wj=worker and worker.digJob
   if worker and worker.hp>0 and wj and (wj.ch or scene.dig)==ch then
    if wj.left[1]==id then table.insert(claims,ch.origin+Vector3.new(wj.cx,0,wj.cz)) end
   else ch.claimed[id]=nil end
  end
 end
 local mode=style.pick
 local picks,sum={},0
 for _,dig in ipairs(candidates) do
  local cube=dig.cube
  local taken,points={},{}
  for id in pairs(dig.claimed) do taken[id]=true end
  -- Sealed gem cells wait for their owner; no drone cuts them.
  for id in pairs(dig.geodes) do taken[id]=true end
  for _,w in ipairs(claims) do table.insert(points,{w.X-dig.origin.X,w.Z-dig.origin.Z}) end
  local random=function() return dig.random:NextNumber() end
  local lx,lz=hr.Position.X-dig.origin.X,hr.Position.Z-dig.origin.Z
  -- Claimed cells also count as gone for support (two jobs never float a cell).
  local opts={taken=taken,gone=taken,takenPoints=points,recent=dig.recent,now=now,random=random,anchorX=lx,anchorZ=lz,maxLayer=Shops.gearValue(data(p),'depth')}
  opts.focusX=point.X-dig.origin.X;opts.focusZ=point.Z-dig.origin.Z
  if plot then
   opts.anchorX=nil;opts.anchorZ=nil
   opts.allow=scene.digPlotCells(plot,dig)
   opts.centerOut=DigCube.PLOT.centerOut
  end
  local hints=dig.hints[d.owner]
  local dx,dz=d.pos.X-dig.origin.X,d.pos.Z-dig.origin.Z
  if mode=='near' then opts.radius=style.near.radius;opts.falloff=style.near.falloff
  elseif mode=='deep' then opts.depthPow=style.depthPow;opts.lead=style.lead end
  opts.weight=function(id,c,apex)
   local w=1
   if mode=='small' then
    -- Small cells right under the drone.
    w=math.clamp((16/c.area)^2,.1,6)*math.exp(-math.sqrt((c.cx-dx)^2+(c.cz-dz)^2)/8)
   elseif mode=='near' then
    -- Stay on the face it is working: next to its last cell, at exposed edges.
    if d.digLastCell and (d.digLastChunk or scene.dig)==dig and table.find(c.neighbors,d.digLastCell) then w*=style.near.adjacent end
    for _,o in ipairs(c.neighbors) do if cube.removed[o] then w*=style.near.exposed;break end end
   elseif mode=='wall' then
    -- Shear the crater walls: cells above the floor with an open side.
    local edge=false
    if c.layer<apex-1 then for _,o in ipairs(c.neighbors) do if cube.removed[o] then edge=true;break end end end
    w=edge and style.wall.edge or style.wall.other
   elseif mode=='ore' and c.ore>0 then w=style.oreBias end
   -- Ore shows in the rock: the crew takes a vein near its focus first.
   if c.ore>0 and mode~='ore' then w*=DigCube.ORE_PULL end
   local frozen=dig.brittle[id]
   if frozen and frozen>now then w*=DigCube.BRITTLE_BIAS end
   if style.hintBias and hints and hints[id] then w*=style.hintBias end
   return w
  end
  local seed,total=DigCube.pick(cube,opts)
  if seed then
   table.insert(picks,{dig=dig,seed=seed,total=total,taken=taken,random=random,lx=lx,lz=lz});sum+=total
  end
 end
 if #picks==0 then
  if plot then scene.digPlotIdle(p,plot,building) end
  return nil
 end
 if plot then plot.busyAt=now end
 local chosen=picks[1]
 if #picks>1 then
  local roll=F.random:NextNumber()*sum
  for _,c in ipairs(picks) do roll-=c.total;if roll<=0 then chosen=c;break end end
 end
 local dig,seed,taken,random,lx,lz=chosen.dig,chosen.seed,chosen.taken,chosen.random,chosen.lx,chosen.lz
 local cube=dig.cube
 local size=style.size
 local cutSize=d.stats.cutSize or 1
 local mul=function(id) return scene.digHpMul(id,dig) end
 local ids,cut,queue
 if size=='cell' then ids={seed}
 elseif size=='line' then
  -- Gridcutter: a line across the player's view (the axis more
  -- perpendicular to seed - player), cut one cell after another.
  local s=cube.cells[seed];local line=style.line
  queue=DigCube.line(cube,seed,{axis=math.abs(s.cx-lx)>=math.abs(s.cz-lz) and 'z' or 'x',sign=random()<.5 and -1 or 1,
   min=line.min,max=math.min(line.max,3+math.floor(cutSize*2)),width=line.width,taken=taken})
  ids={queue[1]}
 elseif size=='cluster' then
  local v=style.volley
  -- With tiered power a volley also reaches wider: its extra budget is
  -- more cells, not just the same few cells broken sooner.
  local wide=DigCube.TIER_POWER and (DigCube.ROLE_POWER[style.role] or 1)>1
  ids=DigCube.cluster(cube,seed,{radius=v.radius*(wide and 1.5 or 1),maxCells=v.maxCells*(wide and 2 or 1),budget=v.budget*d.stats.miningDPS*DigCube.power(style),taken=taken,preferOre=v.preferOre,mul=mul})
 else
  size=size or DigCube.chunkSize(d.role,d.id,d.slot)
  cut=DigCube.CHUNK_SIZES[size]*cutSize
  ids=DigCube.chunk(cube,seed,cut,taken,random)
 end
 -- A plot's edge is the edge: a bigger cut keeps only the cells centred in it.
 if plot then
  local allow=scene.digPlotCells(plot,dig)
  local function inside(id) return id==seed or (allow[id]==true and DigCube.open(cube,id)) end
  local kept={}
  for _,id in ipairs(ids) do if inside(id) then table.insert(kept,id) end end
  ids=kept
  if queue then
   local line={}
   for _,id in ipairs(queue) do if inside(id) then table.insert(line,id) else break end end
   queue=line
  end
 end
 for _,id in ipairs(ids) do dig.claimed[id]=d.id end
 -- First job on this chunk: its rock replaces the ground.
 if not dig.rendered then scene.digRender(dig) end
 local kernel=style.kernel
 -- Work: a Striker's bigger slot chunks move more rock per second (today's
 -- rule, chunkHp over the chunk scale); a role's own chunk size is only its
 -- shape, so its work follows the cells' HP (over cut-size upgrades alone).
 local hpCut=style.size==nil and cut or cutSize
 local hp=0
 if kernel=='beam' or kernel=='slam' or kernel=='pulse' then hp=DigCube.chunkHp(cube,ids,hpCut,mul)
 else for _,id in ipairs(ids) do hp+=cube.cells[id].hp*mul(id) end end
 local _,cx,cz=DigCube.chunkArea(cube,ids)
 local volume=DigCube.volume(cube,ids)
 -- A terrace chunk comes away in pieces from its middle outward; the beam
 -- works on the next piece to go. Shots and volleys break whole cells.
 local job={ch=dig,generation=dig.generation,ids=ids,left=table.clone(ids),key=DigCube.key(ids),code=style.code,style=style,kernel=kernel,size=size,cx=cx,cz=cz,hp=hp,maxHp=hp,
  pieces=DigCube.pieces(cube,ids,style.pieces),stage=0,volume=volume,volFrac=0,rock=DigCube.rockDrops(volume),rockPaid=0,cut=hpCut,
  queue=queue,seq=queue and 1 or nil,nodes={}}
 scene.digAim(job)
 return job
end
-- Point the beam at the chunk's center (DigCube.chunkCenter), where every
-- nested stage grows from: the rock surface there, below any stage already
-- carved out. The drone hovers straight above it. A volley aims at its seed.
function scene.digAim(job)
 local dig=job.ch or scene.dig
 if job.kernel=='volley' then
  local c=dig.cube.cells[job.ids[1]]
  job.contact=dig.origin+Vector3.new(c.cx,c.y1,c.cz);return
 end
 local cx,cz,id=DigCube.chunkCenter(dig.cube,job.ids)
 local c=dig.cube.cells[id]
 local carved=job.pieces and job.pieces[job.stage]
 -- The bottom of the deepest terrace, where the stages are centered.
 local depth=carved and carved.centerDepth or 0
 job.contact=dig.origin+Vector3.new(cx,c.y1-depth,cz)
end
-- Rock for every role but Strikers and Chargers: a fractional carry per
-- drone (one rock per ROCK_PER_UNIT cubic studs), so one-cell roles do not
-- get a whole rock for every small cell.
function scene.digPayRock(d,p,job,volume,position)
 d.digRockCarry=(d.digRockCarry or 0)+volume*(job.style.rockMul or 1)/DigCube.ROCK_PER_UNIT
 local n=math.floor(d.digRockCarry)
 if n>0 then d.digRockCarry-=n;scene.digRock(p,d.owner,job.ids,n,position,job.style.collect,job.ch) end
end
-- One nested stage of a chunk breaks out (a Voronoi cell around its middle,
-- shallower than the layer): it is carved now, the cells themselves stay
-- until the final break (ops flag S<stage>; every client recomputes the
-- shape from the chunk key) and it pays its share of the chunk's rock.
function scene.digChip(job,d,p)
 local dig=job.ch or scene.dig;local cube=dig.cube
 job.stage+=1
 local piece=job.pieces[job.stage]
 table.insert(dig.ops,DigCube.formatOp(job.ids,job.code,0,'S',job.stage))
 scene.digMark(dig)
 if (job.stageAhead or 0)<job.stage then
  table.insert(dig.csg,{generation=dig.generation,ids={},parts=piece.parts,queuedAt=os.clock()})
  -- Remembered until its cells go, so a rebuilt block keeps this pit.
  table.insert(dig.stageParts,{ids=job.ids,parts=piece.parts})
  scene.digCarveLoop(dig)
 end
 local _,px,pz=DigCube.chunkArea(cube,job.ids)
 local floor=piece.parts[1] and piece.parts[1].y0 or cube.cells[job.ids[1]].y0
 local at=dig.origin+Vector3.new(px,floor+1,pz)
 if job.style.rockCarry==false then
  local share=math.floor(job.rock*piece.at)-job.rockPaid
  if share>0 then job.rockPaid+=share;scene.digRock(p,d.owner,job.ids,share,at,nil,dig) end
 else
  scene.digPayRock(d,p,job,job.volume*math.max(0,piece.at-job.volFrac),at);job.volFrac=piece.at
 end
 scene.digAim(job)
end
-- Break off every terrace stage the chunk's damage has reached.
function scene.digChips(job,d,p)
 local progress=math.clamp(1-job.hp/job.maxHp,0,1)
 while job.hp>0 and job.stage<#job.pieces-1 and progress>=job.pieces[job.stage+1].at do scene.digChip(job,d,p) end
end
-- One drone's dig step. A change of chunk, state or stage marks the drone
-- for a snapshot in this same tick (after the ops publish, scene.digFlushOps).
function scene.digDrone(d,p,dt)
 local job=d.digJob
 local key,state,stage=job and job.key or '',d.state,job and job.stage or 0
 scene.digWork(d,p,dt)
 job=d.digJob
 if (job and job.key or '')~=key or d.state~=state or (job and job.stage or 0)~=stage then d.digDirty=true end
end
function scene.digWork(d,p,dt)
 local hr=characterRoot(p)
 -- Owner, Nov 24: "make it so drones dont mine while vacuuming". While its
 -- owner runs the vacuum the crew lets go of its rock (a committed shot
 -- still lands) and follows; it goes back to the plot when it is put away.
 -- Walking off your plot brings the crew with you (owner, Nov 25: "drones
 -- dont follow the player if you leave a plot": away used to be measured
 -- from the plot's centre, half its diagonal plus 24 studs out, so stepping
 -- off it 20 or 30 studs left them digging). Once you have stood on it,
 -- more than 12 studs off its edge is away; they go back to it when you are
 -- within 4. A plot thrown and never walked to keeps the wide radius.
 local plot=p.digPlot
 local away=false
 if plot and hr then
  local x,z=hr.Position.X,hr.Position.Z
  local out=Vector2.new(math.max(plot.x0-x,0,x-plot.x1),math.max(plot.z0-z,0,z-plot.z1)).Magnitude
  if out<=4 then plot.reached=true;plot.away=false
  elseif plot.reached and out>12 and not plot.away then
   -- Walked off the plot: the crew thinks, "!", then follows.
   plot.away=true;scene.alertCrew(p,scene.ALERT.THINK)
  end
  away=plot.away or Vector2.new(x-plot.cx,z-plot.cz).Magnitude>(plot.x1-plot.x0)*.71+24
 end
 if now<math.max(d.thinkUntil or 0,d.alertUntil or 0) and not d.slamRecover then
  if d.digJob then scene.digDrop(d) end
  d.digging=false;d.digPickAt=0
  scene.alertHold(d,dt);return
 end
 -- (Owner, Nov 29 later: "drones should keep mining while vacuuming for
 -- now": only walking away stops them.)
 if away then
  scene.digDrop(d);d.state='Follow';d.mining=false;d.digPickAt=0;d.digging=false
  if hr then move(d,scene.followGoal(d,hr.Position,#p.drones,hr.AssemblyLinearVelocity,dt),dt) end
  return
 end
 if not DroneRoles.isWorker(d.role) or d.hp<=0 then
  scene.digDrop(d);d.state='Follow';d.mining=false
  move(d,scene.followGoal(d,hr.Position,#p.drones,hr.AssemblyLinearVelocity,dt),dt);return
 end
 local job=d.digJob
 local jc=job and (job.ch or scene.dig)
 -- Its chunk started over or was dropped (nobody near): let it go.
 if job and (jc.dropped or (job.generation and job.generation~=jc.generation)) then scene.digDrop(d);job=nil end
 if job and (jc.cube.removed[job.left[1]] or jc.claimed[job.left[1]]~=d.id) then scene.digDrop(d);job=nil end
 -- Walked away: let go of chunks left behind so the crew follows you (a
 -- committed shot still lands: scene.digDrop finishes it).
 if job and hr and not p.digPlot then
  local lx,lz=hr.Position.X-jc.origin.X,hr.Position.Z-jc.origin.Z
  if math.sqrt((job.cx-lx)^2+(job.cz-lz)^2)>DigCube.MINE_RADIUS+8 then scene.digDrop(d);job=nil end
 end
 -- A shot's recovery: hold the firing station a moment before the next pick.
 if not job and now<(d.digHoldUntil or 0) then
  d.mining=false
  local sr=d.slamRecover
  if sr then
   if now-sr.at<sr.hold then
    d.state='BreakerImpact';d.pos=sr.impact;d.velocity=Vector3.zero;d.goal=sr.impact;d.intentGoal=sr.impact;return
   end
   if not sr.recovering then
    sr.recovering=true;d.state='BreakerRecover';d.digDirty=true
    publishBreakerPhase(d,{phase='Recover',phaseAt=now,impact=sr.impact,diveStart=sr.diveStart or sr.impact})
   end
   d.state='BreakerRecover';move(d,sr.hover,dt);return
  end
  move(d,d.digHoldAt or d.pos,dt);return
 end
 d.slamRecover=nil
 if not job and now>=(d.digPickAt or 0) then
  d.digPickAt=now+.2;d.digWarm=nil;d.digProgress=0
  job=scene.digPick(d,p)
  d.digJob=job;d.digCell=job and job.left[1] or nil
 end
 if not job then
  d.state='Follow';d.mining=false
  move(d,scene.followGoal(d,hr.Position,#p.drones,hr.AssemblyLinearVelocity,dt),dt);return
 end
 d.digPoint=job.contact
 d.digging=true
 local kernel=job.kernel
 if kernel=='shot' then scene.digShotStep(d,p,job,dt)
 elseif kernel=='slam' then scene.digSlamStep(d,p,job,dt)
 elseif kernel=='volley' then scene.digVolleyStep(d,p,job,dt)
 elseif kernel=='pulse' then scene.digPulseStep(d,p,job,dt)
 else scene.digBeamStep(d,p,job,dt) end
end
-- Buried gems (Config.GemNodes; owner, Nov 26). Each chunk's cube holds a
-- few crystals of random size, buried or sticking out a little. A gem is a
-- server part in workspace.GemNodes (an invisible block: the crystal is
-- drawn round it on every client, Presentation.GemNodes), anchored while
-- HOLD of the cells touching it are still there (Grip shivers it at two),
-- let go at FALL or fewer as a very heavy physics part the server owns.
-- Since Nov 27 it is a geode on a rope (owner: "as soon as you uncover one,
-- you can attath a rope to it"): once a cell touching it is dug (Exposed)
-- its finder ropes it (GeodeRope), the crew throws ropes too, and with the
-- line taut (you stand Config.GemNodes.ROPE.CLEAR from the nearest hole)
-- holding the pull (GeodePull) works it through the three stages (Stage,
-- each a pause), then it flies (FlyAt) to land where you stand (LandAt) and
-- bursts into gems by its size (Drops), each in the fountain arc, for you.
function scene.gemFolder()
 local F=scene.digField
 F.gemNodes=F.gemNodes or {}
 if F.gemFolder and F.gemFolder.Parent then return F.gemFolder end
 local folder=workspace:FindFirstChild('GemNodes')
 if not folder then folder=Instance.new('Folder');folder.Name='GemNodes';folder.Parent=workspace end
 F.gemFolder=folder
 return folder
end
function scene.gemPlace(ch)
 local F=scene.digField;local G=Config.GemNodes
 scene.gemClear(ch)
 local folder=scene.gemFolder()
 local ok,nodes=pcall(G.place,DigCube,ch.cube,function() return ch.random:NextNumber() end,ch.origin.X,ch.origin.Z)
 if not ok then warn('[GemNodes] '..tostring(nodes));return end
 for _,n in ipairs(nodes) do
  F.gemNodeSerial=(F.gemNodeSerial or 0)+1
  local id='g'..F.gemNodeSerial
  local ore=DigCube.ORES[n.tier]
  local part=Instance.new('Part')
  part.Name='GemNode';part.Size=G.colliderSize(n.r);part.CFrame=G.frame(n,ch.origin)
  part.Anchored=true;part.CanCollide=true;part.CanTouch=false;part.CanQuery=true;part.CastShadow=false
  part.Transparency=1;part.Material=Enum.Material.Glass
  part.CustomPhysicalProperties=PhysicalProperties.new(G.DENSITY,G.FRICTION,0,100,100)
  for k,v in pairs({GemNode=id,Ore=ore.name,Tier=n.tier,Radius=n.r,Seed=n.seed,Grip=math.min(#n.cells,G.HOLD),Loose=false,LooseAt=0,
   Exposed=false,Ready=false,RopedBy=0,RopedAt=0,Taut=false,Pulling=false,Pull=0,PauseUntil=0,SnapAt=0,
   Stage=0,StageAt=0,FlyAt=0,FlyFor=0,FlyApex=0,FlyBy=0,LandAt=0,BrokenAt=0,BreakBy=0,Drops=G.drops(n.r)}) do part:SetAttribute(k,v) end
  part.Parent=folder
  local shell=G.shellCells(ch.cube,n)
  F.gemNodes[id]={id=id,ch=ch,generation=ch.generation,part=part,r=n.r,tier=n.tier,cells=n.cells,seed=n.seed,
   stage=0,credit={},checkAt=0,grip=#n.cells,shell=shell,shellCount=#shell,y=n.y}
 end
 scene.artifactPlace(ch,nodes)
end
-- A chunk starts over or is dropped: its gems go with its rock (a loose one
-- somebody was working breaks open for them instead of vanishing).
function scene.gemClear(ch)
 local F=scene.digField
 scene.artifactClear(ch)
 for id,node in pairs(F.gemNodes or {}) do
  if node.ch==ch and not node.broken then
   scene.geodeUnrope(node)
   if node.flying then scene.geodeOre(node)
   elseif node.loose and next(node.credit) then scene.gemBreak(node)
   else node.part:Destroy();F.gemNodes[id]=nil end
  end
 end
end
function scene.gemRelease(node)
 local part=node.part
 node.loose=true;node.looseAt=now
 if not node.exposed then node.exposed=true;part:SetAttribute('Exposed',true) end
 -- (Out of the rock altogether: it can be roped.)
 if not node.ready then node.ready=true;part:SetAttribute('Ready',true) end
 part.Anchored=false
 pcall(function() part:SetNetworkOwner(nil) end)
 part.AssemblyLinearVelocity=Vector3.new(0,-3,0)
 part:SetAttribute('Grip',math.min(node.grip,Config.GemNodes.HOLD));part:SetAttribute('Loose',true);part:SetAttribute('LooseAt',now)
end
function scene.gemBreak(node)
 local F=scene.digField;local G=Config.GemNodes
 if node.broken then return end
 node.broken=true;node.goneAt=now+1
 local part=node.part
 local best,most=nil,-1
 for owner,v in pairs(node.credit) do if v>most then best,most=owner,v end end
 local at=part.Position
 part.Anchored=true;part.CanCollide=false;part.CanQuery=false
 part:SetAttribute('Stage',#G.STAGES);part:SetAttribute('BreakBy',best or 0);part:SetAttribute('BrokenAt',now)
 local p=best and profiles[best]
 if p then
  F.gemDrops=F.gemDrops or {}
  local n=G.drops(node.r)
  -- Every gem at once, as the clients' freeze ends (G.breakHold; owner,
  -- Nov 27: "ALL the ores should come out at the same time").
  local burst=now+G.breakHold(node.r)
  for k=1,n do
   local a=k/n*math.pi*2+node.seed
   table.insert(F.gemDrops,{at=burst,giveUp=now+12,p=p,owner=best,tier=node.tier,
    position=at+Vector3.new(math.cos(a)*node.r*.35,node.r*.3+.6+(k%3)*.25,math.sin(a)*node.r*.35)})
  end
 end
end
function scene.gemStep()
 local F=scene.digField;local G=Config.GemNodes
 scene.artifactStep()
 scene.testBedStep()
 local nodes=F.gemNodes
 if not nodes then return end
 local dt=math.clamp(now-(F.gemStepAt or now),0,.1);F.gemStepAt=now
 local floor=DigCube.CENTER[2]-60
 for id,node in pairs(nodes) do
  local part=node.part
  local ch=node.ch
  if not part.Parent then scene.geodeUnrope(node);nodes[id]=nil
  elseif node.broken then
   if now>=node.goneAt then part:Destroy();nodes[id]=nil end
  elseif node.flying then scene.geodeFlyStep(node)
  elseif ch.dropped or ch.generation~=node.generation or not ch.cube then scene.geodeUnrope(node);part:Destroy();nodes[id]=nil
  else
   if not node.loose and now>=node.checkAt then
    node.checkAt=now+.2
    local grip=G.grip(ch.cube,node.cells)
    if grip~=node.grip then node.grip=grip;part:SetAttribute('Grip',math.min(grip,G.HOLD)) end
    -- A cell round its shell dug: it is drawn (Exposed). Dug out to
    -- ROPE.UNCOVER with its side open: a few cracks show and it can be
    -- roped (Ready).
    if not node.ready then
     local ready,dug=G.uncovered(ch.cube,node.shell,node.y)
     if not node.exposed and dug>0 then node.exposed=true;part:SetAttribute('Exposed',true) end
     if ready then node.ready=true;part:SetAttribute('Ready',true) end
    end
    -- (On a rope it stays put: the pull brings it out.)
    if grip<=G.FALL and not node.rope then scene.gemRelease(node) end
   end
   if node.rope then scene.geodeRopeStep(node,dt)
   elseif node.loose then
    if part.Position.Y<floor then part:Destroy();nodes[id]=nil
    elseif now-node.looseAt<1.5 then
     -- Just let go, it may sit a little in the rock that held it: the push
     -- out of it never throws it (a heavy thing drops, it does not fly).
     local v=part.AssemblyLinearVelocity
     local flat=Vector3.new(v.X,0,v.Z)
     if flat.Magnitude>6 or v.Y>4 then part.AssemblyLinearVelocity=(flat.Magnitude>6 and flat.Unit*6 or flat)+Vector3.new(0,math.min(v.Y,4),0) end
     local w=part.AssemblyAngularVelocity
     if w.Magnitude>3 then part.AssemblyAngularVelocity=w.Unit*3 end
    end
   end
  end
 end
 local drops=F.gemDrops
 if drops then
  for i=#drops,1,-1 do
   local g=drops[i]
   if now>=g.at then
    if profiles[g.owner]~=g.p or now>g.giveUp then table.remove(drops,i)
    elseif not healthy(g.p) then g.at=now+.5 -- (an autosave holds the player a moment)
    else table.remove(drops,i);scene.digGem(g.p,g.owner,g.tier,DigCube.GEM_VOL,g.position,true,true) end
   end
  end
 end
end
-- A test bed by spawn (owner, Nov 28: "add a test area near spawn to test
-- without having to go out and actually dig"). Testing servers only (Studio,
-- where MA_TestingEnabled is on): a slab of dark stone on the hub grass east
-- of spawn with three geodes already dug out (Ready, their cracks showing),
-- small, middle and big. Rope one (E), back off until the line goes taut,
-- PULL: the whole pull, the carousel, the flight and the catch; then rope the
-- ore and tow it to the sell kiosk. A pulled geode is back in its socket
-- TEST_BED.back seconds later, a new ore each time. They belong to no chunk
-- (a stand-in that never changes) and count as loose for the server, so it
-- never checks rock round them; they are drawn held fast (Grip 3).
scene.TEST_BED={at=Vector3.new(30,0,40),sockets={{-12,1.7},{0,2.9},{13,4.3}},back=3}
function scene.testBedStep()
 local B=scene.testBed
 if B==false then return end
 if not B then
  if not preview then scene.testBed=false;return end
  B={slots={},random=Random.new(),ch={cube={},generation=0,dropped=false,test=true}}
  scene.testBed=B
  local ok,why=pcall(scene.testBedBuild,B)
  if not ok then warn('[TestBed] '..tostring(why));scene.testBed=false;return end
 end
 local F=scene.digField
 for _,slot in ipairs(B.slots) do
  if slot.id and not (F.gemNodes and F.gemNodes[slot.id]) then slot.id=nil;slot.emptyAt=now end
  if not slot.id and now-(slot.emptyAt or -100)>=scene.TEST_BED.back then scene.testGeode(B,slot) end
 end
end
function scene.testBedBuild(B)
 local T=scene.TEST_BED
 local folder=Instance.new('Folder');folder.Name='TestBed';folder.Parent=workspace
 B.folder=folder
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={folder,scene.gemFolder()}
 local function groundAt(x,z)
  local hit=workspace:Raycast(Vector3.new(x,T.at.Y+60,z),Vector3.new(0,-120,0),params)
  return hit and hit.Position.Y or DigCube.GROUND
 end
 local y=groundAt(T.at.X,T.at.Z)
 -- The slab: a thin bed of the shells' stone, so the spot reads at a glance.
 local slab=Instance.new('Part');slab.Name='TestBedSlab';slab.Anchored=true;slab.CanCollide=true;slab.CanTouch=false
 slab.Size=Vector3.new(40,.2,14);slab.CFrame=CFrame.new(T.at.X,y+.1,T.at.Z);slab.Material=Enum.Material.Slate
 local S=Config.GemNodes.SHELL.COLOR;slab.Color=Color3.fromRGB(S[1],S[2],S[3]):Lerp(Color3.new(0,0,0),.25)
 slab.TopSurface=Enum.SurfaceType.Smooth;slab.Parent=folder
 -- Its name floating over it, the vivid UI's outlined words.
 local anchor=Instance.new('Part');anchor.Name='TestBedSign';anchor.Anchored=true;anchor.CanCollide=false;anchor.CanQuery=false;anchor.CanTouch=false
 anchor.Transparency=1;anchor.Size=Vector3.one*.2;anchor.Position=Vector3.new(T.at.X,y+11,T.at.Z);anchor.Parent=folder
 local gui=Instance.new('BillboardGui');gui.Name='Label';gui.Size=UDim2.fromOffset(320,64);gui.LightInfluence=0;gui.MaxDistance=160;gui.Parent=anchor
 for i,line in ipairs({{'TEST GEODES',34,Color3.new(1,1,1)},{'Studio only  ·  rope one with E',18,Color3.fromRGB(255,204,51)}}) do
  local t=Instance.new('TextLabel');t.BackgroundTransparency=1;t.Size=UDim2.new(1,0,0,i==1 and 38 or 24);t.Position=UDim2.fromOffset(0,i==1 and 0 or 38)
  t.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Heavy);t.TextSize=line[2];t.TextColor3=line[3];t.Text=line[1]
  local ink=Instance.new('UIStroke');ink.Color=Color3.fromRGB(34,24,44);ink.Thickness=i==1 and 2 or 1.5;ink.LineJoinMode=Enum.LineJoinMode.Round;ink.Parent=t
  t.Parent=gui
 end
 for i,socket in ipairs(T.sockets) do
  local x,z=T.at.X+socket[1],T.at.Z
  B.slots[i]={at=Vector3.new(x,groundAt(x,z),z),r=socket[2]}
 end
end
function scene.testGeode(B,slot)
 local F=scene.digField;local G=Config.GemNodes
 local folder=scene.gemFolder()
 F.gemNodeSerial=(F.gemNodeSerial or 0)+1
 local id='g'..F.gemNodeSerial
 local tier=B.random:NextInteger(1,#DigCube.ORES)
 local ore=DigCube.ORES[tier]
 local r=slot.r
 local seed=B.random:NextInteger(1,1048576)
 local part=Instance.new('Part')
 part.Name='GemNode';part.Size=G.colliderSize(r)
 -- Sunk a little into the grass, leaning a touch, as if just dug out.
 part.CFrame=CFrame.new(slot.at+Vector3.new(0,r*.85,0))*CFrame.Angles(0,B.random:NextNumber(0,math.pi*2),0)
  *CFrame.Angles(B.random:NextNumber(-.15,.15),0,B.random:NextNumber(-.15,.15))
 part.Anchored=true;part.CanCollide=true;part.CanTouch=false;part.CanQuery=true;part.CastShadow=false
 part.Transparency=1;part.Material=Enum.Material.Glass
 part.CustomPhysicalProperties=PhysicalProperties.new(G.DENSITY,G.FRICTION,0,100,100)
 for k,v in pairs({GemNode=id,Ore=ore.name,Tier=tier,Radius=r,Seed=seed,Grip=G.HOLD,Loose=false,LooseAt=0,
  Exposed=true,Ready=true,RopedBy=0,RopedAt=0,Taut=false,Pulling=false,Pull=0,PauseUntil=0,SnapAt=0,
  Stage=0,StageAt=0,FlyAt=0,FlyFor=0,FlyApex=0,FlyBy=0,LandAt=0,BrokenAt=0,BreakBy=0,Drops=G.drops(r),TestBed=true}) do part:SetAttribute(k,v) end
 part.Parent=folder
 F.gemNodes[id]={id=id,ch=B.ch,generation=0,part=part,r=r,tier=tier,cells={},seed=seed,stage=0,credit={},checkAt=0,
  grip=G.HOLD,shell={},shellCount=0,y=0,loose=true,looseAt=now-10,exposed=true,ready=true,test=true}
 slot.id=id
end
-- Artifacts (Config.Artifacts; owner, Nov 27): a collectible buried in
-- some chunks, held by the cells round it like a gem. Dug out (FREE or
-- fewer cells left) it rises out of the pit and hovers (the server part
-- jumps to the hover spot; From is where it was, every client draws the
-- rise, Presentation.Artifacts). Walk within REACH after SETTLE and it is
-- yours: profile.artifacts goes up (saved, kept through prestige).
function scene.artifactPlace(ch,gems)
 local F=scene.digField;local A=Config.Artifacts
 F.artifacts=F.artifacts or {}
 scene.artifactClear(ch)
 if ch.random:NextNumber()>A.CHANCE then return end
 local ok,node=pcall(A.place,DigCube,Config.GemNodes,ch.cube,function() return ch.random:NextNumber() end,gems)
 if not ok then warn('[Artifacts] '..tostring(node));return end
 if not node then return end
 local folder=workspace:FindFirstChild('Artifacts')
 if not folder then folder=Instance.new('Folder');folder.Name='Artifacts';folder.Parent=workspace end
 F.artifactSerial=(F.artifactSerial or 0)+1
 local id='a'..F.artifactSerial
 local part=Instance.new('Part')
 part.Name='Artifact';part.Size=Vector3.new(2,A.HEIGHT,2)
 part.CFrame=CFrame.new(ch.origin+Vector3.new(node.x,node.y,node.z))*CFrame.Angles(0,node.yaw,0)
 part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.CastShadow=false;part.Transparency=1
 for k,v in pairs({Artifact=id,Seed=node.seed,Free=false,FreeAt=0,TakenBy=0,TakenAt=0}) do part:SetAttribute(k,v) end
 part.Parent=folder
 F.artifacts[id]={id=id,ch=ch,generation=ch.generation,part=part,cells=node.cells,checkAt=0}
end
-- A chunk starts over or is dropped: a buried artifact goes with its rock
-- (a free one stays up for somebody to take).
function scene.artifactClear(ch)
 local F=scene.digField
 for id,a in pairs(F.artifacts or {}) do
  if a.ch==ch and not a.free then a.part:Destroy();F.artifacts[id]=nil end
 end
end
function scene.artifactTake(a,p)
 local A=Config.Artifacts
 local profile=data(p)
 profile.artifacts=(profile.artifacts or 0)+1
 p.dirty=true;p.publishDirty=true
 a.taken=true;a.goneAt=now+1
 a.part:SetAttribute('TakenBy',p.player.UserId);a.part:SetAttribute('TakenAt',now)
 p.player:SetAttribute('MA_Artifacts',profile.artifacts)
 notice(p,profile.artifacts==1 and 'ARTIFACT FOUND' or 'ARTIFACT FOUND · '..profile.artifacts..' COLLECTED')
end
function scene.artifactStep()
 local F=scene.digField;local A=Config.Artifacts
 if not F.artifacts then return end
 for id,a in pairs(F.artifacts) do
  local part=a.part
  local ch=a.ch
  if not part.Parent then F.artifacts[id]=nil
  elseif a.taken then
   if now>=a.goneAt then part:Destroy();F.artifacts[id]=nil end
  elseif not a.free then
   if ch.dropped or ch.generation~=a.generation or not ch.cube then part:Destroy();F.artifacts[id]=nil
   elseif now>=a.checkAt then
    a.checkAt=now+.25
    if Config.GemNodes.grip(ch.cube,a.cells)<=A.FREE then
     -- Up out of the pit to just over the ground (or over where it was).
     local from=part.Position
     local ground=ch.origin.Y+ch.cube.height
     local hover=Vector3.new(from.X,math.max(from.Y,ground)+A.HOVER+A.HEIGHT*.5,from.Z)
     a.free=true;a.freeAt=now
     part:SetAttribute('From',from);part:SetAttribute('FreeAt',now);part:SetAttribute('Free',true)
     part.CFrame=CFrame.new(hover)*part.CFrame.Rotation
    end
   end
  elseif now-a.freeAt>A.LIFE then part:Destroy();F.artifacts[id]=nil
  elseif now-a.freeAt>=A.SETTLE then
   for _,p in pairs(profiles) do
    local hr=healthy(p) and characterRoot(p)
    if hr and (hr.Position-part.Position).Magnitude<=A.REACH then scene.artifactTake(a,p);break end
   end
  end
 end
end
-- The rope pull (Config.GemNodes.ROPE; owner, Nov 27). One rope a player:
-- p.geode is the id of the geode on it, node.rope its state. The clients
-- draw the ropes, the shell falling away, the flight and the fall on your
-- behind from the attributes; the server decides when the line is taut, how
-- far the pull has come and where it lands. (The pickaxe and the crew's
-- beams no longer work on a gem: owner, "hitting it does nothing".)
function scene.geodeRope(p,id)
 -- (Owner, Dec 6: no pulling ore out of the ground while the intro runs;
 -- Dec 9, nor before the Foreman's line reaches them: scene.OPENS.)
 if not scene.opened(p,'geodes') then return end
 local F=scene.digField;local R=Config.GemNodes.ROPE
 local node=F.gemNodes and F.gemNodes[id]
 if not node or node.broken or node.flying or not node.ready or not node.part.Parent then return end
 local hr=characterRoot(p)
 if not hr or (node.part.Position-hr.Position).Magnitude>R.PROMPT+8 then return end
 local other=node.rope
 if other and (other.p==p or profiles[other.owner]==other.p) then return end
 local mine=p.geode and F.gemNodes[p.geode]
 if mine and mine~=node then scene.geodeUnrope(mine) end
 local part=node.part
 if node.loose then part.Anchored=true;part.AssemblyLinearVelocity=Vector3.zero;part.AssemblyAngularVelocity=Vector3.zero end
 node.rope={p=p,owner=p.player.UserId,at=now,progress=node.stage,holding=false,taut=false,pulling=false,pauseUntil=0,checkAt=0,crew=0,crewSeen={}}
 p.geode=node.id
 part:SetAttribute('Pull',node.stage);part:SetAttribute('RopedAt',now);part:SetAttribute('RopedBy',p.player.UserId)
end
-- The rope comes off: it flew, its chunk went, you left, or it snapped
-- (`snap`: you walked past ROPE.MAX).
function scene.geodeUnrope(node,snap)
 local rope=node.rope
 if not rope then return end
 node.rope=nil
 if rope.p and rope.p.geode==node.id then rope.p.geode=nil end
 local part=node.part
 if part.Parent then
  part:SetAttribute('RopedBy',0);part:SetAttribute('Taut',false);part:SetAttribute('Pulling',false);part:SetAttribute('Slack',nil)
  if snap then part:SetAttribute('SnapAt',now) end
 end
end
-- The pull minigame (owner, Nov 28: "once you start pulling yourself and
-- make the line taut, there should be a ui prompt to pull! this enters the
-- player into a pulling minigame"). It is played on the client (GeodeGame);
-- the server takes its word (owner, Nov 26: "stop being so STRICT with the
-- server checking") within limits. Since Nov 28 latest ("remove the three
-- stages"; "your drones give stars ... this can happen as many times as you
-- have drones"; "do poorly in the game, and it ends early") there are no
-- breaks or pauses: 'start' (only on a taut line), 'star' (a full bar: one
-- more of your drones joins and gives a star; each star rolls one modifier,
-- luckier for a clean round, shown only once it has landed) and 'finish'
-- (every star given: the charge; or `fail`, the line gave: the strain and
-- the yank; then it flies).
-- (Owner, Dec 6: "all drones should be able to 'pull' not just mining
-- drones": every drone of the crew that is up, then every helper drone
-- that is free to (Helpers H:canPull), in that order: scene.geodeDrone and
-- scene.geodeHelper give each its place in the fan by that rank.)
function scene.geodeCrew(p)
 local n=0
 for _,o in ipairs(p.drones) do if o.hp>0 then n+=1 end end
 return n
end
function scene.geodeWorkers(p)
 return scene.geodeCrew(p)+(scene.helpers and scene.helpers:pullers(p) or 0)
end
-- Friends (owner, Dec 1: "friend stuff"): each Roblox friend standing
-- within FRIEND_NEAR studs when a pull starts lends FRIEND_CLOVERS clovers
-- (up to the pull's most). Friendship is asked once per pair, off the
-- pull's path (IsFriendsWith yields); until it answers they count as not.
scene.FRIEND_NEAR,scene.FRIEND_CLOVERS=90,2
scene.friendPairs={}
function scene.friendsWith(p,q)
 local a,b=p.player.UserId,q.player.UserId
 local key=math.min(a,b)..':'..math.max(a,b)
 local known=scene.friendPairs[key]
 if known==nil then
  scene.friendPairs[key]=false
  task.spawn(function()
   local ok,yes=pcall(function() return p.player:IsFriendsWith(b) end)
   scene.friendPairs[key]=ok and yes==true
  end)
  return false
 end
 return known
end
function scene.friendsNear(p)
 local hr=characterRoot(p)
 local n=0
 if not hr then return 0 end
 for _,q in pairs(profiles) do
  if q~=p and not q.leaving then
   local other=characterRoot(q)
   if other and (other.Position-hr.Position).Magnitude<=scene.FRIEND_NEAR and scene.friendsWith(p,q) then n+=1 end
  end
 end
 return n
end
-- How long a pull lasts (owner, Dec 6: "you just have an amount of time
-- (not shown)"): longer for a bigger rock and for each clover it can give,
-- a little different each time; never shown.
function scene.geodePullTime(r,starMax)
 local R=Config.GemNodes.ROPE
 local t=R.TIME_BASE+R.TIME_STAR*(starMax or 1)+R.TIME_R*(r or 2)
 t*=1+scene.gemRandom:NextNumber(-R.TIME_SPREAD,R.TIME_SPREAD)
 return math.clamp(t,R.TIME_MIN,R.TIME_MAX)
end
function scene.geodeCommand(p,action,payload)
 if type(payload)~='table' or type(payload.id)~='string' then return end
 if action=='GeodeRope' then scene.geodeRope(p,payload.id);return end
 local node=scene.digField.gemNodes and scene.digField.gemNodes[payload.id]
 local rope=node and node.rope
 if not rope or rope.p~=p or rope.flyAt then return end
 local G=Config.GemNodes;local M=Config.OreMods
 local part=node.part
 local op=payload.op
 local game=rope.game
 if op=='start' then
  if game or not rope.taut then return end
  local workers=scene.geodeWorkers(p)
  local friends=scene.friendsNear(p)
  if friends>0 then
   workers+=friends*scene.FRIEND_CLOVERS
   notice(p,(friends==1 and 'A friend is' or friends..' friends are')..' here · +'..friends*scene.FRIEND_CLOVERS..' stars')
  end
  rope.game={startAt=now,stars=0,starAt=now,starMax=math.clamp(workers,1,G.ROPE.STARS),crew=0,mods={},odds={},lucks={},mask=0,tugs=0,tugAt=0}
  -- (Its time: kept here, never sent; geodeRopeStep ends it.)
  rope.game.endAt=now+scene.geodePullTime(node.r,rope.game.starMax)
  rope.pulling=true
  for k,v in pairs({Game=true,GameAt=now,Pulling=true,Stars=0,StarMax=rope.game.starMax,Crew=0,Failed=false,Tugs=0}) do part:SetAttribute(k,v) end
 elseif not game then return
 elseif op=='tug' then
  -- A tug in the green: random bits of the shell come off (every client
  -- knocks the same ones off from Tugs).
  if now<game.tugAt+G.ROPE.TUG_GAP then return end
  game.tugs+=1;game.tugAt=now
  part:SetAttribute('Tugs',game.tugs)
 elseif op=='star' then
  if game.stars>=game.starMax or now<game.starAt+G.ROPE.STAR_GAP then return end
  game.stars+=1;game.starAt=now
  -- (The drone that gave it is on the rope from now on.)
  game.crew=math.min(game.stars,scene.geodeWorkers(p))
  local q=math.clamp(tonumber(payload.q) or 0,0,1)
  local luck=q>=.95 and 2 or 1+q*.5
  local bit,chance=M.roll(function() return scene.gemRandom:NextNumber() end,game.mask,luck)
  if bit then
   game.mask=bit32.bor(game.mask,bit)
   table.insert(game.mods,bit);table.insert(game.odds,M.oneIn(chance));table.insert(game.lucks,luck>=1.95 and 2 or 1)
   -- (Kept: every modifier you have rolled, so a first one shows NEW;
   -- GeodeGame reads MA_ModsSeen as the pull starts.)
   local prof=data(p)
   if prof and not bit32.btest(prof.modsSeen or 0,bit) then prof.modsSeen=bit32.bor(prof.modsSeen or 0,bit);p.dirty=true;p.publishDirty=true end
  end
  local total=1
  for _,n in ipairs(game.odds) do total*=n end
  node.mask=game.mask;node.odds=total;node.stars=game.stars
  part:SetAttribute('Mods',table.concat(game.mods,','));part:SetAttribute('ModOdds',table.concat(game.odds,','))
  part:SetAttribute('ModLuck',table.concat(game.lucks,','));part:SetAttribute('OreOdds',total)
  part:SetAttribute('Crew',game.crew);part:SetAttribute('StarAt',now);part:SetAttribute('Stars',game.stars)
 elseif op=='finish' then
  -- Every star in: one last charge and crack. The line gave: the strain,
  -- the slow moment and the yank. Then out it comes.
  local fail=payload.fail==true and game.stars<game.starMax
  -- (The item loop, owner Nov 29: "the rock animation and everything still
  -- plays! make it just show the stuff". A geode holds a formula, so the
  -- pull ends in a short yank and the formula is there: no luck charge, no
  -- flight, no reveal. Quick tells GeodeGame.)
  local hold=.45
  rope.flyAt=now+hold
  node.stars=game.stars
  part:SetAttribute('Quick',true)
  part:SetAttribute('Failed',fail);part:SetAttribute('ChargeFor',hold)
  part:SetAttribute('ChargeAt',now);part:SetAttribute('Pulling',true)
 end
end
-- Clear of every hole (owner: "at least a few studs away from the nearest
-- hole"): standing on the ground's top, no dug cell within ROPE.CLEAR.
function scene.geodeClear(position)
 local R=Config.GemNodes.ROPE
 local ground=DigCube.GROUND
 if position.Y<ground+1.2 then return false end
 for _,ring in ipairs({0,R.CLEAR*.4,R.CLEAR*.75,R.CLEAR}) do
  local n=ring==0 and 1 or 10
  for k=1,n do
   local a=k/n*math.pi*2
   local top=scene.digSurface(position.X+math.cos(a)*ring,position.Z+math.sin(a)*ring)
   if top and top<ground-.8 then return false end
  end
 end
 return true
end
function scene.geodeRopeStep(node,dt)
 local G=Config.GemNodes;local R=G.ROPE
 local rope=node.rope;local p=rope.p;local part=node.part
 local hr=profiles[rope.owner]==p and characterRoot(p)
 if not hr then scene.geodeUnrope(node);return end
 local offset=hr.Position-part.Position
 if offset.Magnitude>R.MAX and not rope.game then scene.geodeUnrope(node,true);return end
 if now>=rope.checkAt then
  rope.checkAt=now+.15
  local far=Vector3.new(offset.X,0,offset.Z).Magnitude>=R.MIN+node.r
  local clear=scene.geodeClear(hr.Position)
  local taut=far and clear
  -- (Once the pull is on, the line stays taut.)
  if rope.game then taut=true end
  if taut~=rope.taut then rope.taut=taut;part:SetAttribute('Taut',taut) end
  -- Why it is slack, for the chip's word: in a hole (or at its lip) backing
  -- up does nothing, you have to climb out onto open ground (seen in play,
  -- Dec 7: "Back up" in the pit you dug the geode out of).
  local slack=(not taut) and ((not clear) and 'hole' or 'near') or nil
  if part:GetAttribute('Slack')~=slack then part:SetAttribute('Slack',slack) end
 end
 -- The charge is done: it flies.
 if rope.flyAt then
  -- (Owner, Dec 6: "make sure pulling something still makes it fly
  -- over": the yank throws it over to your feet, it lands, and it bursts
  -- into its dust and its formula there: scene.geodeFly, geodeOre.)
  if now>=rope.flyAt then scene.geodeFly(node,hr) end
  return
 end
 -- A pull left running (the client gone quiet) ends on its own.
 local game=rope.game
 if game and now-game.startAt>R.GAME_MAX then scene.geodeCommand(p,'GeodeGame',{id=node.id,op='finish'}) end
 -- Its time is up: out it comes, with the clovers it has.
 if game and not rope.flyAt and game.endAt and now>=game.endAt then scene.geodeCommand(p,'GeodeGame',{id=node.id,op='finish'}) end
end
-- Out it comes: an arc from where it was to just short of your feet. The
-- ropes come off at once (the tension is gone: you land on your behind).
-- A geode that holds a formula (Quick, all of them since Nov 29) lands,
-- lies there a beat (QUICK_SETTLE) and bursts: no modifier reveal, so its
-- modifiers are not shown (their looks meant ore that is no longer paid).
scene.QUICK_SETTLE=.55
function scene.geodeFly(node,hr)
 local G=Config.GemNodes;local R=G.ROPE
 local rope=node.rope;local part=node.part
 local from=part.Position
 local feet=hr.Position
 local toward=Vector3.new(from.X-feet.X,0,from.Z-feet.Z)
 toward=toward.Magnitude>.5 and toward.Unit or Vector3.xAxis
 local ahead=R.AHEAD+node.r*.5
 local x,z=feet.X+toward.X*ahead,feet.Z+toward.Z*ahead
 local floor=scene.digSurface(x,z) or (feet.Y-3)
 local to=Vector3.new(x,floor+node.r*R.REST,z)
 local distance=(to-from).Magnitude
 local duration=G.flyTime(distance)
 -- (It lies there through its reveal, one modifier a star: GemNodes.revealTime.)
 local quick=part:GetAttribute('Quick')==true
 if quick then part:SetAttribute('Mods','');part:SetAttribute('ModOdds','');part:SetAttribute('ModLuck','') end
 -- (What flies out is its formula: rolled now, drawn in the air.)
 if quick then scene.itemSourceRoll(part,node) end
 local settle=quick and scene.QUICK_SETTLE or R.SETTLE+G.revealTime(#Config.OreMods.parse(part:GetAttribute('Mods')))
 node.flying={landAt=now+duration,breakAt=now+duration+settle,to=to,floor=floor}
 node.credit={[rope.owner]=1}
 for _,d in ipairs(rope.p.drones) do if d.geodeRope==node.id then d.geodeRope=nil;d.digDirty=true;if d.state=='Rope' then d.state='Follow' end end end
 part.Anchored=true;part.CanCollide=false
 -- (Owner, Dec 6: "dust shuld come when the rock breaks": the rock bursts
 -- off as it leaves, so its dust is credited now, before FlyAt, and the
 -- client bursts it there; geodeOre then skips it.)
 if rope.p then scene.geodeDust(rope.p,part,node) end
 for k,v in pairs({FlyFrom=from,FlyTo=to,FlyAt=now,FlyFor=duration,FlyApex=G.apex(distance),FlyBy=rope.owner,LandAt=now+duration}) do part:SetAttribute(k,v) end
 scene.geodeUnrope(node)
end
-- The yank: the rock is gone in a glint where it lay (GemNodeView keep) and
-- the formula stands there (geodeOre, scene.itemSource). The ropes come off.
function scene.geodePop(node)
 local rope=node.rope
 node.credit={[rope.owner]=1}
 for _,d in ipairs(rope.p.drones) do if d.geodeRope==node.id then d.geodeRope=nil;d.digDirty=true;if d.state=='Rope' then d.state='Follow' end end end
 scene.geodeUnrope(node)
 scene.geodeOre(node)
end
function scene.geodeFlyStep(node)
 local f=node.flying
 if not f.landed and now>=f.landAt then
  f.landed=true
  node.part.CFrame=Config.GemNodes.landFrame(node.seed,f.to)
 end
 if now>=f.breakAt then scene.geodeOre(node) end
end
-- What landed is the ore (owner, Nov 28: "dont split the ore any more, what
-- dropped IS the ore"): one gem of its size (GemNodes.oreKg) and ore, with
-- every modifier the pull rolled, lying where it landed, drawn as big as the
-- crystal was. Its odds go with it (OreOdds) for its label.
function scene.geodeOre(node)
 local G=Config.GemNodes
 if node.broken then return end
 node.broken=true;node.goneAt=now+1.5
 local part=node.part
 local owner=next(node.credit)
 local at=part.Position
 part.Anchored=true;part.CanCollide=false;part.CanQuery=false
 local p=owner and profiles[owner]
 -- (Its dust first, so the burst and its name come with the break; a
 -- flown geode had it when its rock broke, in geodeFly.)
 if p then scene.geodeDust(p,part,node) end
 part:SetAttribute('Kept',true);part:SetAttribute('BreakBy',owner or 0);part:SetAttribute('BrokenAt',now)
 if not p then return end
 -- The item loop (owner, Nov 29: "if you find a geode, you pull the SOURCE
 -- of the item"): what lands is the formula, not a gem (scene.itemSource).
 if scene.itemSource(p,part,node) then return end
 local tier=node.tier
 local roll={kg=G.oreKg(node.r),mask=node.mask or 0}
 local cargo,ore=scene.digGemCargo(tier,DigCube.GEM_VOL,1,0,roll)
 if not cargo then return end
 local F=scene.digField;local profile=data(p)
 -- (Off the dig field, e.g. the test bed, there is no dig surface: the
 -- floor it landed on, from its flight.)
 local floor=(scene.digSurface(at.X,at.Z) or (node.flying and node.flying.floor) or (at.Y-node.r))
 local color=Color3.fromRGB(ore.color[1],ore.color[2],ore.color[3])
 scene.spawnOrePickup(F.template,{owner=owner,runId=profile.run.id,nodeId='dig:gem:'..scene.digNextGem(),
  material=cargo,tierMaterial=ore.material,value=Workshop.saleItem(cargo).cash,stone=false,rareGem=true,units=1,raw=true,oreArc=false,
  floor=floor+.22,reachBonus=0,modifiers=roll.mask,digTier=tier,digVolume=DigCube.GEM_VOL,digRoll=roll,
  chipSize=G.oreSize(node.r),oreOdds=node.odds or 1,oreMods=part:GetAttribute('Mods') or '',oreName=ore.name,oreStars=part:GetAttribute('Stars') or 0,oreStarMax=part:GetAttribute('StarMax') or 0,returnUntil=now+DigCube.PLOT.gemWait},
  at,Vector3.zero,color)
 p.dirty=true;p.publishDirty=true
end
-- Its dust (owner, Dec 6; Shops.DUST): the geode bursts into dust of its
-- ore, more for a bigger geode and for each clover the pull earned. The
-- client bursts it and floats its name (GemNodeView keep: DustOre,
-- DustAmount); the shops' dust costs spend it.
function scene.geodeDustAmount(r,stars)
 return math.max(10,math.floor(36*(r or 2)^1.35*(1+.15*(stars or 0))/5+.5)*5)
end
function scene.geodeDust(p,part,node)
 if node.dusted then return end
 node.dusted=true
 local ore=math.clamp(math.floor(tonumber(node.tier) or 1),1,#DigCube.ORES)
 local stars=tonumber(part:GetAttribute('Stars')) or 0
 -- (The Filters, Shops.dustBonus: more of every dust.)
 local n=Shops.addDust(data(p),ore,scene.geodeDustAmount(node.r,stars)*(1+Shops.dustBonus(data(p))/100))
 if n<=0 then return end
 part:SetAttribute('DustOre',ore);part:SetAttribute('DustAmount',n)
 p.dirty=true;p.publishDirty=true
end
------------------------------------------------------------------ items
-- The item loop's first build (Items; docs/ITEM_LOOP.md section 9): rock
-- knocks loose a Sticky Bomb now and then (scene.itemRoll, from digBreak);
-- walk over it to take it into the toolbar (scene.itemStep); throw it
-- (UseItem, scene.itemUse) and it sticks, ticks and blows out a small
-- crater (scene.itemBoom). Each geode also gives its source, the Sticky
-- Formula (scene.itemSource, from geodeOre), which a research drone
-- (Helpers 'Research') copies into a bomb every minute.
-- Loose items and bombs in flight are parts in workspace.ItemDrops; the
-- client's ItemView bobs, arcs, ticks and bursts them from their attributes.
scene.itemLoose={}
scene.itemBombs={}
scene.itemSerial=0
function scene.itemFolder()
 local f=scene.itemDropsFolder
 if f and f.Parent then return f end
 f=workspace:FindFirstChild('ItemDrops')
 if not f then f=Instance.new('Folder');f.Name='ItemDrops';f.Parent=workspace end
 scene.itemDropsFolder=f
 return f
end
-- Items of `kind` already on their way to `owner` (lying loose for them).
function scene.itemComing(owner,kind)
 local n=0
 for _,r in pairs(scene.itemLoose) do if r.owner==owner and r.kind==kind and not r.source then n+=1 end end
 return n
end
-- Into the toolbar; MA_ItemGot ('kind|serial|how') lets the slot pulse.
function scene.itemGive(p,kind,how)
 local Items=Shops.Items
 if not p or not p.session or not Items.add(data(p),kind) then return false end
 p.dirty=true;p.publishDirty=true
 scene.itemSerial+=1
 p.player:SetAttribute('MA_ItemGot',kind..'|'..scene.itemSerial..'|'..(how or 'drop'))
 return true
end
function scene.itemPart(kind,size,position)
 local item=Shops.Items.ITEMS[kind]
 local part=Instance.new('Part');part.Name=item.short;part.Shape=Enum.PartType.Ball;part.Size=Vector3.one*size
 part.Anchored=true;part.CanCollide=false;part.CanQuery=false;part.CanTouch=false
 part.Material=Enum.Material.SmoothPlastic;part.Color=Color3.fromRGB(item.color[1],item.color[2],item.color[3])
 part.Position=position;part:SetAttribute('ItemKind',kind)
 return part
end
-- A research drone's copy (Helpers stepResearch; owner, Nov 29 later: "it
-- should also drop it instead of like putting it into your inventory"):
-- it falls from the drone at `from` to the ground under it, a loose item
-- only its owner can take, like one from rock.
function scene.itemDropAt(p,kind,from)
 if not p or not p.session or p.leaving or not Shops.Items.ITEMS[kind] then return false end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 local skip={scene.itemFolder()}
 if p.player.Character then table.insert(skip,p.player.Character) end
 params.FilterDescendantsInstances=skip
 local hit=workspace:Raycast(from,Vector3.yAxis*-80,params)
 local root=characterRoot(p)
 local ground=hit and hit.Position or (root and root.Position-Vector3.yAxis*3) or from-Vector3.yAxis*6
 local part=scene.itemPart(kind,1.3,ground+Vector3.yAxis*.7)
 part:SetAttribute('Owner',p.player.UserId);part:SetAttribute('BornAt',now);part:SetAttribute('From',from)
 part.Parent=scene.itemFolder()
 scene.itemLoose[part]={part=part,owner=p.player.UserId,kind=kind,at=now}
 return true
end
-- A loose item of `kind` for `p`, popping out of `from` to land at `at`.
function scene.itemLooseAt(p,kind,from,at)
 local part=scene.itemPart(kind,1.3,at)
 part:SetAttribute('Owner',p.player.UserId);part:SetAttribute('BornAt',now);part:SetAttribute('From',from)
 part.Parent=scene.itemFolder()
 scene.itemLoose[part]={part=part,owner=p.player.UserId,kind=kind,at=now}
 return part
end
-- A break: maybe an item pops out of it for its owner (which one by the
-- items' rock weights, Items.roll).
function scene.itemRoll(p,d,center,dig)
 if not p or not p.session or p.leaving then return end
 local Items=Shops.Items
 local mine=type(d.id)=='string' and d.id:sub(1,6)=='shovel'
 local profile=data(p)
 local owner=p.player.UserId
 -- (The intro: rock gives nothing until step 5; then your first blow there
 -- drops one, a Sticky Bomb if there is room.)
 local step=scene.introStep(p)
 if step and step<scene.INTRO_OPENS.items then return end
 if step and mine and not p.tutorialDropped then
  p.tutorialDropped=true
  local pick
  for _,k in ipairs(Items.ORDER) do if Items.room(profile,k,scene.itemComing(owner,k)) then pick=k;break end end
  if pick then scene.itemLooseAt(p,pick,center,center+Vector3.yAxis*1.4) else p.tutorialGot=true end
  return
 end
 local kind=Items.roll(profile,mine,dig.random:NextNumber(),function(k) return scene.itemComing(owner,k) end,dig.random:NextNumber())
 if mine then p.dirty=true end
 if not kind then return end
 scene.itemLooseAt(p,kind,center,center+Vector3.yAxis*1.4)
end
-- Using one (UseItem {kind, point}). Thrown items arc from the hand to
-- `point` and stick (LandAt), then go off `fuse` later (BoomAt). Ramiel is
-- not thrown: it lifts off the hand to hover over you (From -> Hover by
-- LandAt), and its trench runs from in front of you (Start) toward `point`
-- for its length (To).
function scene.itemUse(p,payload)
 local Items=Shops.Items
 if type(payload)~='table' then return end
 local kind,point=payload.kind,payload.point
 local item=Items.ITEMS[kind]
 if not item or typeof(point)~='Vector3' or point.X~=point.X or point.Y~=point.Y or point.Z~=point.Z then return end
 local root=characterRoot(p)
 if not root or p.busy or now<(p.itemAt or 0) then return end
 local flat=Vector3.new(point.X-root.Position.X,0,point.Z-root.Position.Z).Magnitude
 if flat>Items.THROW+2 or math.abs(point.Y-root.Position.Y)>40 then return end
 -- (Blind playtest, Dec 5: a Gravity Well thrown onto the landing plot took
 -- its charge and did nothing. Where its whole reach is ground that is
 -- never dug, DigCube.neverDug, it is not spent.)
 do
  local reach=math.max(tonumber(item.radius) or 0,tonumber(item.reach) or 0)
  local at=point
  if item.use=='aim' then
   local dir=Vector3.new(point.X-root.Position.X,0,point.Z-root.Position.Z)
   if dir.Magnitude<1 then dir=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z) end
   dir=dir.Magnitude>1e-3 and dir.Unit or Vector3.zAxis
   at=root.Position+dir*(3+(tonumber(item.length) or 0));reach=0
  end
  if DigCube.neverDug(at.X,at.Z,-reach) and DigCube.neverDug(point.X,point.Z,-reach) then
   p.itemAt=now+.35
   notice(p,'Solid stone here · use it out on the grass');return
  end
 end
 if not Items.take(data(p),kind) then notice(p,'No '..item.name..' left');return end
 scene.orderTick(p,'item',1)
 p.itemAt=now+.35;p.dirty=true;p.publishDirty=true
 local from=root.Position+Vector3.yAxis*1.5
 local b={owner=p.player.UserId,kind=kind,point=point}
 local part
 if item.use=='aim' then
  local dir=Vector3.new(point.X-root.Position.X,0,point.Z-root.Position.Z)
  if dir.Magnitude<1 then dir=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z) end
  dir=dir.Magnitude>1e-3 and dir.Unit or Vector3.zAxis
  local hover=root.Position+Vector3.yAxis*item.lift-dir*1.5
  local function ground(x,z,y) return Vector3.new(x,scene.digField and scene.digSurface(x,z) or y,z) end
  local s0=root.Position+dir*3
  local s1=root.Position+dir*(3+item.length)
  local start=ground(s0.X,s0.Z,point.Y)
  local finish=ground(s1.X,s1.Z,point.Y)
  local land=now+item.rise
  part=scene.itemPart(kind,1.2,hover)
  part:SetAttribute('Hover',hover);part:SetAttribute('Start',start);part:SetAttribute('To',finish)
  part:SetAttribute('Dir',dir)
  b.landAt=land;b.boomAt=land+item.fuse;b.start=start;b.dir=dir;b.point=start
  part:SetAttribute('LandAt',land);part:SetAttribute('BoomAt',b.boomAt)
 else
  local land=now+.45+.012*flat
  part=scene.itemPart(kind,1.1,point)
  part:SetAttribute('To',point)
  b.landAt=land;b.boomAt=land+item.fuse
  part:SetAttribute('LandAt',land);part:SetAttribute('BoomAt',b.boomAt)
 end
 part:SetAttribute('Owner',p.player.UserId);part:SetAttribute('Bomb',true)
 part:SetAttribute('From',from);part:SetAttribute('ThrowAt',now)
 part:SetAttribute('Radius',item.radius)
 part:SetAttribute('EndAt',b.landAt+Items.span(kind))
 part.Parent=scene.itemFolder()
 b.part=part
 table.insert(scene.itemBombs,b)
end
-- Which cells an item takes, and when (seconds after it goes off): its
-- shape (Items ITEMS shape). `want` gives, for a cell's world x,z, how many
-- layers of rock deep it may go there and when its top goes; `step` how
-- much later each layer under goes. A cell is never cut under rock that
-- stays: every cell over one it takes goes too, a moment before it (the
-- cells are big, about 10 studs, so a shaft or a deep bowl takes the rock
-- over its rim). The fallback (never a dud): with nothing taken, the
-- nearest `least` cells within `reach` that can be dug now go at once.
function scene.itemUsable(dig,cube,id)
 return not cube.removed[id] and not (cube.fixed and cube.fixed[id]) and not (cube.sealed and cube.sealed[id]) and not dig.geodes[id]
end
function scene.itemPlanCells(item,b,center,span,want,step,low)
 local out,near={},{}
 local point=b.point
 for _,c in ipairs(DigCube.chunksNear(center.X,center.Z,span)) do
  local i,j=c[1],c[2]
  local dig=scene.digField.chunks[DigCube.chunkKey(i,j)]
  if dig and dig.ready and dig.cube and not scene.digBlocked(i,j) then
   local cube=dig.cube
   local ly=point.Y-dig.origin.Y
   local stack,plan,order={},{},{}
   for L=1,#cube.layers do
    -- (A shaft: the cell of each layer nearest the middle goes all the way.)
    local nearest,best=nil,item.radius
    if item.shape=='column' then
     for _,id in ipairs(cube.layers[L].cells) do
      local cell=cube.cells[id]
      local d=math.sqrt((cell.cx+dig.origin.X-point.X)^2+(cell.cz+dig.origin.Z-point.Z)^2)
      if not cube.removed[id] and d<best then nearest,best=id,d end
     end
    end
    for _,id in ipairs(cube.layers[L].cells) do
     if not cube.removed[id] then
      local cell=cube.cells[id]
      local over=0
      for _,upper in ipairs(DigCube.above(cube,id)) do if stack[upper] then over=math.max(over,stack[upper]) end end
      stack[id]=over+1
      if scene.itemUsable(dig,cube,id) and cell.y1>=ly-(low or 8) then
       local wx,wz=cell.cx+dig.origin.X,cell.cz+dig.origin.Z
       local reach,delay=want(wx,wz)
       if id==nearest then reach=item.depth end
       if reach and stack[id]<=reach then plan[id]=delay+over*(step or 0);table.insert(order,id) end
       local dist=math.sqrt((wx-point.X)^2+(wz-point.Z)^2)
       if item.reach and dist<=item.reach and math.abs(cell.y1-ly)<=10 and DigCube.diggable(cube,id) then
        table.insert(near,{dig=dig,id=id,t=0,d=dist+math.abs(cell.y1-ly)*.5})
       end
      end
     end
    end
   end
   -- The rock over what it takes goes first.
   local work=table.clone(order)
   while #work>0 do
    local id=table.remove(work)
    for _,upper in ipairs(DigCube.above(cube,id)) do
     if not cube.removed[upper] and scene.itemUsable(dig,cube,upper) then
      local t=math.max(0,plan[id]-.04)
      if plan[upper]==nil or plan[upper]>t then plan[upper]=t;table.insert(work,upper) end
     end
    end
   end
   -- (Under rock that cannot go, nothing goes.)
   for L=1,#cube.layers do
    for _,id in ipairs(cube.layers[L].cells) do
     if plan[id] then
      for _,upper in ipairs(DigCube.above(cube,id)) do
       if not cube.removed[upper] and not plan[upper] then plan[id]=nil;break end
      end
      if plan[id] then table.insert(out,{dig=dig,id=id,t=plan[id]}) end
     end
    end
   end
  end
 end
 if #out==0 and #near>0 then
  table.sort(near,function(x,y) return x.d<y.d end)
  for k=1,math.min(item.least or 1,#near) do table.insert(out,near[k]) end
 end
 return out
end
-- The Tesla Coil's hops: from the rock nearest where it stands, each jump
-- to rock open to the air 4 to `hop` studs on that it has not struck,
-- leaning away from where it has been; every strike takes what is open
-- within `splash` of it. Returns the cells and the strike points.
function scene.itemPlanChain(item,b)
 local point=b.point
 local span=item.hop*2.2
 local cand={}
 for _,c in ipairs(DigCube.chunksNear(point.X,point.Z,span)) do
  local i,j=c[1],c[2]
  local dig=scene.digField.chunks[DigCube.chunkKey(i,j)]
  if dig and dig.ready and dig.cube and not scene.digBlocked(i,j) then
   local cube=dig.cube
   for id,cell in ipairs(cube.cells) do
    if scene.itemUsable(dig,cube,id) and DigCube.diggable(cube,id) then
     local w=Vector3.new(cell.cx+dig.origin.X,cell.y1+dig.origin.Y,cell.cz+dig.origin.Z)
     if math.abs(w.Y-point.Y)<=14 and (w-point).Magnitude<=span then table.insert(cand,{dig=dig,id=id,w=w}) end
    end
   end
  end
 end
 local out,hops,used={},{},{}
 if #cand==0 then return out,hops end
 local rng=Random.new(math.floor(now*1000)%2147483647)
 local at=point
 local first=nil
 for _,c in ipairs(cand) do
  local d=(c.w-point).Magnitude
  if not first or d<first.d then first={c=c,d=d} end
 end
 local cur=first.c
 local away=Vector3.zero
 for h=1,item.hops do
  if not cur then break end
  used[cur]=true
  table.insert(hops,cur.w)
  local t=(h-1)*item.gap
  for _,c in ipairs(cand) do
   if not used[c] and c.dig==cur.dig and (c.w-cur.w).Magnitude<=item.splash then used[c]=true;table.insert(out,{dig=c.dig,id=c.id,t=t+.03}) end
  end
  table.insert(out,{dig=cur.dig,id=cur.id,t=t})
  away=(cur.w-at)
  at=cur.w
  local best,score=nil,-1e9
  for _,c in ipairs(cand) do
   if not used[c] then
    local d=(c.w-at).Magnitude
    if d>=4 and d<=item.hop then
     local lean=away.Magnitude>.1 and (c.w-at).Unit:Dot(away.Unit) or 0
     local sc=lean*1.4+rng:NextNumber(0,1.6)-math.abs(d-item.hop*.6)*.06
     if sc>score then best,score=c,sc end
    end
   end
  end
  cur=best
 end
 return out,hops
end
-- What an item takes, by its shape. Ramiel's trench runs from Start along
-- Dir; the others are round where it landed.
function scene.itemPlan(b)
 local item=Shops.Items.ITEMS[b.kind]
 local point=b.point
 local shape=item.shape
 local r=item.radius
 local function round(f) return function(x,z) local d=math.sqrt((x-point.X)^2+(z-point.Z)^2);if d>r then return nil end;return f(d) end end
 if shape=='chain' then return scene.itemPlanChain(item,b) end
 if shape=='line' then
  local dir,start=b.dir,b.start
  local mid=start+dir*item.length*.5
  return scene.itemPlanCells(item,b,mid,item.length*.5+item.width+2,function(x,z)
   local rel=Vector3.new(x-start.X,0,z-start.Z)
   local t=rel:Dot(dir)
   if t<-1 or t>item.length then return nil end
   local perp=(rel-dir*t).Magnitude
   if perp>item.width then return nil end
   return perp<=item.width*.5 and item.depth or 1,math.max(0,t)/item.speed
  end,.09,14)
 elseif shape=='ring' then
  return scene.itemPlanCells(item,b,point,r+1,round(function(d) return item.depth,d/item.speed end),0)
 elseif shape=='well' then
  return scene.itemPlanCells(item,b,point,r+1,round(function(d)
   return d<=r*.45 and item.depth or d<=r*.8 and 2 or 1,item.pull*(.12+.62*(1-d/r))
  end),.14,12)
 elseif shape=='column' then
  return scene.itemPlanCells(item,b,point,r+1,round(function(d)
   return d<=r*.62 and item.depth or 2,.04+(d/r)*.12
  end),item.burn*.78/math.max(1,item.depth),40)
 end
 return scene.itemPlanCells(item,b,point,math.max(r,item.reach or 0),round(function(d)
  return d<=r*.55 and item.depth or 1,0
 end),0)
end
-- The style each shape breaks with (DigCube STYLES; its rubble, DigCubeView).
scene.ITEM_STYLE={crater='Blast',ring='Quake',chain='Tesla',well='Well',line='Trench',column='Shaft'}
-- It goes off: the plan is made and its cells are queued by time
-- (scene.itemBreakDue takes them as their moment comes).
function scene.itemBoom(b)
 local item=Shops.Items.ITEMS[b.kind]
 b.part:SetAttribute('BoomedAt',now)
 b.queue={};b.broke=0
 local p=profiles[b.owner]
 if not p or not p.session or p.leaving or not scene.digField then return end
 local cells,hops=scene.itemPlan(b)
 table.sort(cells,function(x,y) return x.t<y.t end)
 b.queue=cells
 if hops and #hops>0 and b.part.Parent then
  local bits={}
  for _,h in ipairs(hops) do table.insert(bits,string.format('%.2f,%.2f,%.2f',h.X,h.Y,h.Z)) end
  b.part:SetAttribute('Hops',table.concat(bits,';'))
 end
 b.part:SetAttribute('Planned',#cells)
 scene.itemBreakDue(b)
end
function scene.itemBreakDue(b)
 local q=b.queue
 if not q or #q==0 then return end
 local p=profiles[b.owner]
 if not p or not p.session or p.leaving then b.queue={};return end
 local style=DigCube.STYLES[scene.ITEM_STYLE[Shops.Items.ITEMS[b.kind].shape] or 'Blast'] or DigCube.STYLES.Blast or DigCube.STYLES.Shovel
 local digger={owner=b.owner,role=style.role,id='item'..b.owner}
 local by,order={},{}
 local k=0
 while k<#q and now>=b.boomAt+q[k+1].t do
  k+=1
  local n=q[k]
  if not n.dig.cube.removed[n.id] then
   local list=by[n.dig]
   if not list then list={};by[n.dig]=list;table.insert(order,n.dig) end
   table.insert(list,n.id)
  end
 end
 if k==0 then return end
 table.move(q,k+1,#q,1);for _=1,k do table.remove(q) end
 for _,dig in ipairs(order) do
  local ids=by[dig]
  b.broke+=#ids
  scene.digBreak({ch=dig,ids=ids,left=table.clone(ids),style=style,code=style.code},digger,p)
 end
 if b.part.Parent then b.part:SetAttribute('BoomBroke',b.broke) end
end
-- A geode holds a source (owner, Nov 29): where it lands lies the formula,
-- a glowing vial, for its puller to walk over and take (scene.itemStep).
-- The pull's final word names it (the rock's SourceName, GeodeGame).
-- True when it did (geodeOre then drops no gem).
-- Which source: by the geode weights, the pull's stars leaning it rare
-- (Nov 30). Rolled once, as the geode leaves the ground (scene.geodeFly), so
-- what flies out is drawn as that formula (owner, Dec 8: "pulling something
-- from a geode should not use the old crystal models"; GemNodeView prize).
function scene.itemSourceRoll(part,node)
 if node.sourceKind then return node.sourceKind end
 local Items=Shops.Items
 local stars=tonumber(part:GetAttribute('Stars')) or 0
 local rng=Random.new((node.seed or 0)+math.floor(now*1000)%100000)
 local kind=Items.geodeSource(rng:NextNumber(),stars)
 local item=Items.ITEMS[kind]
 if not item then return nil end
 node.sourceKind=kind
 part:SetAttribute('Source',kind);part:SetAttribute('SourceName',item.source)
 part:SetAttribute('SourceColor',Color3.fromRGB(item.color[1],item.color[2],item.color[3]))
 return kind
end
function scene.itemSource(p,part,node)
 local Items=Shops.Items
 local stars=tonumber(part:GetAttribute('Stars')) or 0
 local rng=Random.new((node.seed or 0)+math.floor(now*1000)%100000+7)
 local kind=scene.itemSourceRoll(part,node)
 local item=kind and Items.ITEMS[kind]
 scene.orderTick(p,'geode',1,{ground=scene.groundName(part.Position.X,part.Position.Z)})
 if not item then return false end
 -- Items spill out of it too (owner, Nov 30: "they shouild have a chance to
 -- be found naturally and in geodes"), rolled the same way, room allowing.
 local owner=p.player.UserId
 for n=1,Items.geodeBonus(rng:NextNumber(),rng:NextNumber(),stars) do
  local open={}
  for _,k in ipairs(Items.ORDER) do if Items.room(data(p),k,scene.itemComing(owner,k)) then table.insert(open,k) end end
  if #open==0 then break end
  local bonus=Items.pick(open,'geode',rng:NextNumber(),1/(1+Items.GEODE_LUCK*stars))
  local a=rng:NextNumber()*math.pi*2+n*2.1
  local land=part.Position+Vector3.new(math.cos(a)*3.2,0,math.sin(a)*3.2)
  local floor=scene.digField and scene.digSurface(land.X,land.Z) or (part.Position.Y-(node.r or 1))
  scene.itemLooseAt(p,bonus,part.Position+Vector3.yAxis*1.5,Vector3.new(land.X,floor+.9,land.Z))
 end
 local at=part.Position
 local floor=math.max(scene.digSurface(at.X,at.Z) or -1e9,at.Y-(node.r or 1))
 local vial=Instance.new('Part');vial.Name=item.source;vial.Size=Vector3.new(1.1,1.7,1.1)
 vial.Anchored=true;vial.CanCollide=false;vial.CanQuery=false;vial.CanTouch=false
 vial.Material=Enum.Material.Neon;vial.Color=Color3.fromRGB(item.color[1],item.color[2],item.color[3])
 vial.Position=Vector3.new(at.X,floor+1.3,at.Z)
 vial:SetAttribute('ItemKind',kind);vial:SetAttribute('Source',true)
 vial:SetAttribute('Owner',p.player.UserId);vial:SetAttribute('BornAt',now)
 vial.Parent=scene.itemFolder()
 -- (Taken once its name has been on screen a moment.)
 local wait=.8
 scene.itemLoose[vial]={part=vial,owner=p.player.UserId,kind=kind,at=now,source=true,readyAt=now+wait}
 return true
end
-- The drone bay (Items bodies and shells, DroneBayView): shells bought,
-- the miners you own, and a move dragged in the bay (BayMove {what, from,
-- to, kind}: Items.move). A miner's shell coming off or going on rebuilds
-- the crew (a bare miner is parked: scene.runtimeFleet).
function scene.itemGear(p)
 local profile=data(p)
 return Shops.Items.gearShells(function(id) return Shops.gearLevel(profile,id) end,scene.introNoFree(p))
end
-- A new start gets no free helper shells (Items.gearShells); a tester in the
-- intro keeps theirs (they are only grounded until it ends: ctx.starting).
function scene.introNoFree(p)
 return data(p).newStart==true and p.tutorialTest~=true
end
function scene.itemFleet(p)
 local out={}
 for _,owned in ipairs(data(p).fleet) do out[owned.id]=true end
 return out
end
-- (Studio only: a few things to try the bay with, once per profile.)
function scene.itemKit(p)
 if not RunService:IsStudio() or p.itemKitDone then return end
 -- (Blind playtest, Dec 4 late: the kit put eight unexplained slots on a new
 -- player's toolbar and spare shells in a bay whose shop called them locked,
 -- all through the intro the owner tests here. It waits for the intro's end.)
 if scene.tutorialActive(p) then return end
 p.itemKitDone=true
 if Shops.Items.kit(data(p)) then p.dirty=true;p.publishDirty=true end
end
function scene.itemBodies(p)
 scene.itemKit(p)
 local out={}
 for i,body in ipairs(Shops.Items.bodies(data(p),scene.itemGear(p))) do out[i]=body.shell or 'Bare' end
 return out
end
function scene.itemBayMove(p,payload)
 if type(payload)~='table' or not scene.introOpen(p,'bay') then return end
 local what=payload.what=='shell' and 'shell' or 'gadget'
 local from=type(payload.from)=='string' and #payload.from<=120 and payload.from or nil
 local to=type(payload.to)=='string' and #payload.to<=120 and payload.to or nil
 local kind=type(payload.kind)=='string' and payload.kind or nil
 local Items=Shops.Items
 local moved,made=Items.move(data(p),what,from,to,kind,scene.itemGear(p),scene.itemFleet(p))
 if moved then
  p.dirty=true
  -- (A Mining Shell on a bare drone: a starter miner still waiting flies, else a new miner.)
  if made=='miner' then
   local profile=data(p)
   local waiting=profile.newStart==true and math.min(Shops.GEAR_BY_ID.miner.max,profile.starterDrones or 0) or 0
   local out=Shops.gearLevel(profile,'miner')
   if out<waiting then
    profile.gear=type(profile.gear)=='table' and profile.gear or {}
    profile.gear.miner=out+1
    -- (not one that is parked as a ball of its own)
    local bare=Items.state(profile).bare
    local owned=profile.fleet[out+1]
    if owned and type(bare)=='table' then bare[owned.id]=nil end
   else Pro.addMiner(profile) end
  end
  if what=='shell' then rebuildFleet(p);if logistics then logistics:refresh(p) end;scene.tutorialTick(p) end
  if scene.helpers then scene.helpers:sync(p) end
 end
 p.publishDirty=true
end
-- The Merge Machine (Items.merge; ShopStands.mergeStation, on the deck by
-- the Drone Bay): hold a press's prompt and two drones of that press's
-- core colour become one of the next. Open at Items.MERGE_AT cores.
function scene.mergeAt(p,level)
 if not healthy(p) or scene.introStep(p) then return end
 local Items=Shops.Items
 local profile=data(p)
 if not atStation(p,scene.mergeStation,20) then notice(p,'Visit the Merge Machine.');return end
 scene.itemBodies(p)
 if not Shops.mergeOpen(profile) then notice(p,'The Merge Machine opens at '..Items.MERGE_AT..' drone cores');return end
 local from,to=Items.CORES[level],Items.CORES[level+1]
 if not from or not to then return end
 if not Items.merge(profile,level,scene.itemGear(p)) then
  notice(p,'Needs 2 drones with a '..string.lower(from.name)..' core. Miners do not merge')
  return
 end
 p.dirty=true;p.publishDirty=true
 if scene.helpers then scene.helpers:sync(p) end
 ShopStands.mergePulse(level)
 notice(p,to.name..' core! It fits shells that need '..to.worth..' cores')
end
function scene.itemTakeSource(p,kind)
 local Items=Shops.Items
 local profile=data(p)
 local first=Items.totalSources(profile)==0
 local bodies=Items.bodies(profile,scene.itemGear(p))
 if not Items.grantSource(profile,kind) then return false end
 -- (Into the first research drone holding nothing, if there is one; else
 -- the backpack.)
 for _,body in ipairs(bodies) do
  if Items.job(body.shell)=='Research' and not body.gadget then body.gadget=kind;break end
 end
 p.dirty=true;p.publishDirty=true
 scene.itemSerial+=1
 p.player:SetAttribute('MA_SourceGot',kind..'|'..scene.itemSerial)
 local item=Items.ITEMS[kind]
 local have=Items.sources(profile,kind)
 -- (Dec 8: the first opens the research station in the hub.)
 notice(p,first and (item.source..'! The research station in the hub is open: drag it in to make '..item.name..'s')
  or (item.source..' #'..have))
 return true
end
-- The research station (Items.lab; owner, Dec 8). Its chambers and rack
-- come from the shops (Shops 'chamber' and 'rack'); its timers are the
-- server's clock, so it caught up on whatever it made while you were away
-- the first time it runs for you (scene.labStep).
function scene.labSize(p)
 local profile=data(p)
 return Shops.gearValue(profile,'chamber'),Shops.gearValue(profile,'rack')
end
-- Runs p's station up to now. Each item made pulses its vial on the screen
-- (MA_LabMade 'kind|serial|count') and, when you are not at the station, says so.
function scene.labRun(p)
 local Items=Shops.Items
 local profile=data(p)
 if not Items.labOpen(profile) then return end
 local chambers,rack=scene.labSize(p)
 local made=Items.labTick(profile,now,chambers,rack)
 if #made==0 then return end
 p.dirty=true;p.publishDirty=true
 scene.itemSerial+=1
 p.player:SetAttribute('MA_LabMade',made[#made]..'|'..scene.itemSerial..'|'..#made)
 local item=Items.ITEMS[made[#made]]
 if item and not atStation(p,scene.labStation,24) then
  local lab=Items.lab(profile,chambers)
  notice(p,(#made>1 and (#made..' items ready at the research station') or (item.name..' ready at the research station'))
   ..(#lab.out>=rack and ' · rack full' or ''))
 end
end
function scene.labStep()
 if now<(scene.labNext or 0) then return end
 scene.labNext=now+1
 for _,p in pairs(profiles) do
  if p.session and not p.leaving then
   local ok,err=pcall(scene.labRun,p)
   if not ok then warn('[Research] '..tostring(err)) end
  end
 end
end
-- A drag at the station (Lab {op, from, to, kind}; Items.labMove), or
-- taking from the rack (op 'take', at: a rack index or nil for all).
function scene.labCommand(p,payload)
 local Items=Shops.Items
 if type(payload)~='table' or not healthy(p) then return end
 local profile=data(p)
 if not Items.labOpen(profile) then notice(p,'The research station opens with your first formula. Pull a geode');return end
 if not atStation(p,scene.labStation,24) then notice(p,'Visit the research station.');return end
 scene.labRun(p)
 local chambers=scene.labSize(p)
 local op=payload.op
 local function index(v) return type(v)=='number' and v==v and v%1==0 and v>=1 and v<=Items.RACK_MAX and v or nil end
 if op=='take' then
  local owner=p.player.UserId
  local taken=Items.labTake(profile,payload.at~=nil and index(payload.at) or nil,function(k) return scene.itemComing(owner,k) end)
  if #taken==0 then
   notice(p,'No room in your toolbar for that')
  else
   for _,k in ipairs(taken) do
    scene.itemSerial+=1
    p.player:SetAttribute('MA_ItemGot',k..'|'..scene.itemSerial..'|research')
   end
   -- (The chambers that were holding at done start again.)
   scene.labRun(p)
  end
  p.dirty=true;p.publishDirty=true
  return
 end
 -- (Dust finishes a chamber's print now: Shops.dustFinishCost, paid from
 -- the biggest pile, Shops.dustPayer. Owner, Dec 9: "make sure dust has a use".)
 if op=='dust' then
  local i=index(payload.from)
  local lab=Items.lab(profile,chambers)
  local slot=i and i<=chambers and lab.slots[i]
  if not slot or not slot.k then return end
  local _,rack=scene.labSize(p)
  if #lab.out>=rack then notice(p,'The rack is full. Take something first');return end
  local done,left=Items.labProgress(slot,now)
  if done>=1 then return end
  local need=Shops.dustFinishCost(left)
  local ore=Shops.dustPayer(profile,need)
  if not ore then notice(p,'Not enough dust · '..need..' of one kind finishes this');return end
  profile.geodeDust[ore]-=need
  slot.t=now-Items.labTime(slot.k)
  scene.labRun(p)
  p.player:SetAttribute('MA_LabDusted',string.format('%d|%d|%d|%d',i,ore,need,math.floor(now*10)))
  p.dirty=true;p.publishDirty=true
  return
 end
 if op~='put' and op~='move' and op~='out' then return end
 local kind=type(payload.kind)=='string' and Items.ITEMS[payload.kind] and payload.kind or nil
 if Items.labMove(profile,op,index(payload.from),index(payload.to),kind,now,chambers,scene.itemGear(p)) then
  p.dirty=true
 end
 p.publishDirty=true
end
function scene.itemStep()
 local Items=Shops.Items
 for part,r in pairs(scene.itemLoose) do
  local p=profiles[r.owner]
  if not part.Parent or not p or p.leaving then
   scene.itemLoose[part]=nil;part:Destroy()
  else
   local root=characterRoot(p)
   local age=now-r.at
   if root and age>.7 and not p.busy and now>=(r.readyAt or 0) then
    local near=(root.Position-part.Position).Magnitude<=Items.PICKUP or age>=Items.LOOSE_LIFE+(r.readyAt and r.readyAt-r.at or 0)
    if near and (r.source or Items.room(data(p),r.kind)) then
     scene.itemLoose[part]=nil
     if r.source then scene.itemTakeSource(p,r.kind) else scene.itemGive(p,r.kind,'drop') end
     part:SetAttribute('TakenAt',now);part:SetAttribute('TakenBy',r.owner)
     Debris:AddItem(part,.6)
    end
   end
  end
 end
 for k=#scene.itemBombs,1,-1 do
  local b=scene.itemBombs[k]
  if now>=b.boomAt then
   local ok,err=pcall(function()
    if not b.queue then scene.itemBoom(b) else scene.itemBreakDue(b) end
   end)
   if not ok then warn('[Items] boom failed: '..tostring(err));b.queue={} end
   -- (Done once its last cell has gone and its show is over.)
   local endAt=b.part and b.part:GetAttribute('EndAt') or b.boomAt
   if #b.queue==0 and now>=endAt then
    table.remove(scene.itemBombs,k)
    if b.part then Debris:AddItem(b.part,2.5) end
   end
  end
 end
end
-- A worker of a player with a geode on a rope holds a rope too: it drops
-- its rock and hangs in a fan round its owner, on the far side from the
-- geode, leaning back while the pull is on. False (and let go) when its
-- owner has none. Since Nov 28 latest ("all you see is the drones yourself
-- and the rock"; "your drones give stars") every drone that can give a star
-- comes to the fan as the pull starts and waits there (GeodeWait), and
-- shoots its grapple in (GeodeRope) when its star is given.
function scene.geodeDrone(d,p,hr,dt)
 local F=scene.digField
 local id=p.geode
 local node=id and F.gemNodes and F.gemNodes[id]
 local rope=node and node.rope
 local rank=0
 if rope and rope.game and rope.p==p then
  for _,o in ipairs(p.drones) do if o.hp>0 then rank+=1;if o==d then break end end end
 end
 if not rope or rope.p~=p or not rope.game or rank<1 or rank>rope.game.starMax then
  d.geodeWait=nil
  if d.geodeRope then d.geodeRope=nil;d.digDirty=true;if d.state=='Rope' then d.state='Follow' end end
  return false
 end
 if d.digJob then scene.digDrop(d) end
 d.digging=false;d.mining=false;d.digWarm=nil;d.slamRecover=nil;d.digHoldUntil=nil
 local roped=rank<=rope.game.crew
 if roped then
  d.geodeWait=nil
  if d.geodeRope~=id or d.state~='Rope' then d.geodeRope=id;d.state='Rope';d.digDirty=true end
 else
  d.geodeWait=id
  if d.geodeRope then d.geodeRope=nil;d.digDirty=true end
  if d.state=='Rope' then d.state='Follow' end
 end
 local at=node.part.Position
 move(d,scene.geodeFanGoal(at,hr.Position,rank,roped,rope.pulling),dt)
 d.digPoint=at
 if roped then rope.crewSeen[d.id]=now end
 return true
end
-- A helper drone's part in its owner's pull (Helpers H:geodeStep): nil when
-- there is none for it (it goes on with its job), else where it flies, the
-- geode's id and whether it is on the rope yet. `index` counts the helpers
-- free to pull, after the crew.
function scene.geodeHelper(p,index)
 local F=scene.digField
 local id=p.geode
 local node=id and F and F.gemNodes and F.gemNodes[id]
 local rope=node and node.rope
 local hr=characterRoot(p)
 if not hr or not rope or rope.p~=p or not rope.game then return nil end
 local rank=scene.geodeCrew(p)+index
 if rank>rope.game.starMax then return nil end
 local roped=rank<=rope.game.crew
 return scene.geodeFanGoal(node.part.Position,hr.Position,rank,roped,rope.pulling),id,roped,node.part.Position
end
function scene.geodeFanGoal(at,you,rank,roped,pulling)
 local away=Vector3.new(you.X-at.X,0,you.Z-at.Z)
 away=away.Magnitude>.5 and away.Unit or Vector3.xAxis
 local side=Vector3.new(-away.Z,0,away.X)
 -- (Owner, Nov 28 latest: "animate drones so that they never cloud the
 -- view". In two wings out to the sides, over halfway from you to the
 -- geode, low: the pull's camera sits behind you looking down the line to
 -- the geode, so nothing hangs near it or between it and you or the rock,
 -- and they sit small, off to the sides of the screen; their ropes run in
 -- to the rock from the sides. One right, one left, each pair further out.
 -- A drone still waiting for its clover hangs a little higher and further
 -- out; one on the rope leans back on it. The puller's client also eases
 -- any that still drift into the view out of it: GeodeRope droneDodge.)
 local sign=rank%2==1 and 1 or -1
 local tier=math.ceil(rank/2)
 local span=Vector3.new(at.X-you.X,0,at.Z-you.Z).Magnitude
 -- (Over halfway to the rock and not far out: seen from behind you they
 -- sit small either side of it, not looming at the screen's edges.)
 -- (Each pair further out, further back toward you and higher, so from
 -- behind you no drone hides behind another.)
 local goal=you-away*(span*.55-1.8*(tier-1))+side*sign*(4.6+3.4*(tier-1))+Vector3.yAxis*(2.2+1.1*(tier-1))
 if not roped then goal+=side*sign*1.2+Vector3.yAxis*1.4 elseif pulling then goal+=away*.8 end
 return goal
end
-- A yielding save freezes dig work: shift the job's clocks so no charge,
-- shot or pulse skips ahead (the slam's phase clock is d.breaker's).
function scene.digPause(d,dt)
 local job=d.digJob
 if d.digWarm then d.digWarm+=dt end
 if d.digHoldUntil then d.digHoldUntil+=dt end
 if not job then return end
 for _,key in ipairs({'lockAt','nextDart','nextPulse','contactAt'}) do if job[key] then job[key]+=dt end end
 for _,dart in ipairs(job.darts or {}) do dart.at+=dt end
end
-- Hold still at the firing station for a moment after a shot breaks.
function scene.digRecover(d,seconds)
 d.digHoldUntil=now+seconds;d.digHoldAt=d.pos;d.digPickAt=now+seconds
end
-- Naps (owner, Nov 26: "bring back the battery system and when they are
-- low they float down to somewhere clear of mining, then drop, and after
-- settling with physics, little "z"s float out from the drone for some
-- time"). A worker's battery drains only while it digs; empty, it lets go
-- of its rock, drifts down to a quiet spot just off the plot (Drowsy),
-- sleeps there while it recharges (Sleep: the client drops the cube with
-- physics and floats z's out of it), then wakes (Wake: a little hop) and
-- goes back to work. Each drone has its own stamina, so a crew never naps
-- all at once. Nobody else changes: no charger trip, no lost work.
scene.NAP={WORK=75,SLEEP=18,WAKE=1.4,SPEED=7,HOVER=3.2,MARGIN=7,REST=1.1,STAMINA={1,.84,1.18,.92,1.08,.78,1.24,.96}}
function scene.napDrain(d)
 local cap=d.stats.batteryCapacity or 0
 local stamina=scene.NAP.STAMINA[((d.slot or 1)-1)%#scene.NAP.STAMINA+1]
 return cap/(scene.NAP.WORK*stamina)
end
-- A quiet patch of ground for a nap: just off the edge of the plot nearest
-- the drone (spread a little by slot), else beside its owner.
function scene.napSpot(d,p,hr)
 local from=d.pos;local plot=p.digPlot;local x,z
 if plot then
  local m=scene.NAP.MARGIN
  local dx,dz=from.X-plot.cx,from.Z-plot.cz
  local hw,hd=math.max(1,(plot.x1-plot.x0)*.5),math.max(1,(plot.z1-plot.z0)*.5)
  if math.abs(dx)/hw>=math.abs(dz)/hd then
   x=dx>=0 and plot.x1+m or plot.x0-m;z=math.clamp(from.Z,plot.z0+2,plot.z1-2)
  else
   z=dz>=0 and plot.z1+m or plot.z0-m;x=math.clamp(from.X,plot.x0+2,plot.x1-2)
  end
 else
  local base=hr and hr.Position or from
  local away=Vector3.new(from.X-base.X,0,from.Z-base.Z)
  away=away.Magnitude>.1 and away.Unit or Vector3.new(1,0,0)
  x,z=base.X+away.X*9,base.Z+away.Z*9
 end
 local angle=(d.slot or 1)*2.4
 x+=math.cos(angle)*2.4;z+=math.sin(angle)*2.4
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 local skip={droneFolder}
 for _,pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(skip,pl.Character) end end
 params.FilterDescendantsInstances=skip
 local hit=workspace:Raycast(Vector3.new(x,from.Y+30,z),Vector3.new(0,-(from.Y+30-DigCube.CENTER[2]+40),0),params)
 local y=hit and hit.Position.Y or scene.digSurface(x,z) or DigCube.GROUND
 return Vector3.new(x,y,z)
end
-- One drone's nap step; true while it naps (the rest of droneStep waits).
function scene.napStep(d,p,hr,dt)
 local N=scene.NAP;local cap=d.stats.batteryCapacity or 0
 if cap<=0 or not DroneRoles.isWorker(d.role) then d.nap=nil;scene.tuckDone(d);return false end
 local nap=d.nap
 if not nap then
  if p.digging and d.digging and d.digJob then d.battery=math.max(0,math.min(cap,d.battery or cap)-scene.napDrain(d)*dt) end
  if (d.battery or cap)>0 or d.state=='BreakerImpact' or d.state=='BreakerRecover' or d.slamRecover then return false end
  scene.digDrop(d);d.digJob=nil;d.digCell=nil;d.digging=false;d.mining=false;d.digWarm=nil
  scene.tuckDone(d)
  nap={phase='Drowsy',spot=scene.napSpot(d,p,hr),at=now};d.nap=nap;d.state='Drowsy';d.digDirty=true
 end
 if nap.phase=='Drowsy' then
  -- A slow, sleepy drift down to just above the spot.
  local goal=nap.spot+Vector3.yAxis*N.HOVER
  local offset=goal-d.pos;local distance=offset.Magnitude
  local step=math.min(distance,N.SPEED*dt)
  d.velocity=distance>.01 and offset.Unit*(step/math.max(dt,1e-3)) or Vector3.zero
  d.pos+=distance>.01 and offset.Unit*step or Vector3.zero
  d.goal=goal;d.intentGoal=goal;d.state='Drowsy'
  if distance<.35 or now-nap.at>14 then
   nap.phase='Sleep';nap.sleepAt=now;d.state='Sleep';d.digDirty=true
   d.pos=nap.spot+Vector3.yAxis*N.REST;d.goal=d.pos;d.intentGoal=d.pos;d.velocity=Vector3.zero
  end
 elseif nap.phase=='Sleep' then
  -- (A Charger drone's cable on it charges it napBoost times as fast: Helpers.)
  d.battery=math.min(cap,(d.battery or 0)+cap/N.SLEEP*dt*(d.napBoost or 1));d.state='Sleep';d.velocity=Vector3.zero
  if d.battery>=cap then nap.phase='Wake';nap.wakeAt=now;d.state='Wake';d.digDirty=true;scene.tuckDone(d)
  elseif not nap.tucked then scene.tuckPrompt(d,p) end
 else
  d.state='Wake';d.velocity=Vector3.zero
  if now-nap.wakeAt>=N.WAKE then
   d.nap=nil;d.state='Follow';d.digPickAt=now+.3;d.digDirty=true;scene.tuckDone(d)
   d.pos+=Vector3.yAxis*2;return false
  end
 end
 return true
end
-- Beam roles (today's laser): hover over the chunk, charge, then cut it
-- down; terrace stages break off on the way.
function scene.digBeamStep(d,p,job,dt)
 local goal=job.contact+Vector3.new(0,job.style.hover or 6.5,0)
 if (d.pos-goal).Magnitude>2.4 then d.state='Travel';d.mining=false;d.digWarm=nil;d.warmAt=nil;move(d,goal,dt);return end
 move(d,goal,dt)
 -- The field drones' charge-up: the published warmup start and length drive
 -- the same beam startup on every client. Long enough to see the charge
 -- (the owner asked for it back): about the drone's own warmup per chunk,
 -- longer for the first shot after a rest. A Gridcutter running on along
 -- its line keeps its beam lit (job.hot).
 if not d.digWarm then
  d.digWarm=now
  local rested=now-(d.lastBeamAt or -math.huge)>scene.FIRST_CHARGE_REST
  d.digWarmFor=job.hot and 0 or (rested and 1.3 or math.clamp(d.stats.warmup or .8,.7,1.1))
 end
 if not d.mining then d.warmAt=d.digWarm end
 local dps=d.stats.miningDPS*DigCube.power(job.style)
 local warmLeft=math.max(0,d.digWarmFor-(now-d.digWarm))
 scene.digAhead(job,dps*math.max(0,scene.digCarveLead()-warmLeft))
 if now-d.digWarm<d.digWarmFor then d.state='Warmup';d.mining=false;return end
 if not d.mining then d.beamSince=now end
 d.state='Mine';d.mining=true;d.lastBeamAt=now
 job.hp-=d.stats.miningDPS*DigCube.power(job.style)*dt
 d.digProgress=math.clamp(1-job.hp/job.maxHp,0,1)
 scene.digChips(job,d,p)
 if job.hp<=0 then
  scene.digBreak(job,d,p)
  if job.queue then scene.digNextLine(d,p,job) end
 end
end
-- Gridcutter: the beam runs on to the next cell of its line, if it is still
-- free and cuttable (sequence ops C1, C2...).
function scene.digNextLine(d,p,job)
 local dig=job.ch or scene.dig;local cube=dig.cube
 local id=job.queue[(job.seq or 1)+1]
 if not id or cube.removed[id] or (cube.sealed and cube.sealed[id]) or dig.claimed[id] or dig.geodes[id] then return end
 local taken={}
 for cid in pairs(dig.claimed) do taken[cid]=true end
 for gid in pairs(dig.geodes) do taken[gid]=true end
 if not DigCube.diggable(cube,id,taken) then return end
 local c=cube.cells[id]
 job.seq=(job.seq or 1)+1;job.ids={id};job.left={id};job.key=tostring(id);job.cx=c.cx;job.cz=c.cz
 job.hp=DigCube.chunkHp(cube,job.ids,job.cut,function(x) return scene.digHpMul(x,dig) end);job.maxHp=job.hp
 job.pieces=DigCube.pieces(cube,job.ids,job.style.pieces);job.stage=0
 job.volume=DigCube.volume(cube,job.ids);job.volFrac=0;job.rock=DigCube.rockDrops(job.volume);job.rockPaid=0
 job.broken=nil;job.committed=nil;job.stageAhead=nil;job.hot=true;job.nodes={}
 dig.claimed[id]=d.id
 scene.digAim(job)
 d.digJob=job;d.digCell=id;d.digPickAt=0
end
-- Carve ahead (shot and volley jobs): once a shot is committed, its non-gem
-- cells go to the CSG queue before the break, so the hole is there when the
-- rubble flies. A committed job always finishes (scene.digDrop).
function scene.digCarveAhead(job)
 local dig=job.ch or scene.dig;local cube=dig.cube
 -- The first break into a new layer always pays a gem (digBreak). Choose
 -- that cell now, the farthest from the middle, so it is never carved
 -- ahead and can still seal. (Off with DigCube.LAYER_GEM: gems are rare.)
 local layer=cube.cells[job.ids[1]] and cube.cells[job.ids[1]].layer or 1
 -- (Shots and volleys always carved theirs; that gem bursts out, as before.)
 if DigCube.LAYER_GEM and not (job.style and job.style.carveAhead) and layer>(dig.deepest or 1) and layer>(dig.promised or 1) then
  local any=false
  for _,id in ipairs(job.ids) do if dig.gems[id] then any=true;break end end
  if not any then
   local cx,cz=DigCube.chunkCenter(cube,job.ids)
   local best,score=nil,-math.huge
   for _,id in ipairs(job.ids) do
    local c=cube.cells[id]
    if not cube.removed[id] and not dig.carved[id] then
     local s=(c.cx-cx)^2+(c.cz-cz)^2
     if s>score then best,score=id,s end
    end
   end
   if best then dig.gems[best]={tier=DigCube.layerTier(layer),count=1};dig.promised=layer end
  end
 end
 local ids={}
 for _,id in ipairs(job.ids) do if not dig.gems[id] and not dig.carved[id] then table.insert(ids,id) end end
 if #ids==0 then return end
 for _,id in ipairs(ids) do dig.carved[id]=true end
 job.committed=true
 table.insert(dig.csg,{generation=dig.generation,ids=ids,queuedAt=os.clock()})
 scene.digCarveLoop(dig)
end
-- Carve ahead for every role (owner, Nov 22: the rubble came before the hole):
-- the piece about to break is cut a moment before its break op, while its
-- client proxy still covers it, so the hole is already there when the
-- rubble flies. A nested stage queues its pit; the final piece its cells
-- (scene.digCarveAhead, which commits the job). Only the next piece: a later
-- one has no proxy over it yet.
function scene.digCarveLead()
 return scene.digField.carveLead or .9
end
function scene.digCarvePiece(job)
 local dig=job.ch or scene.dig
 local k=job.stage+1
 local piece=job.pieces and job.pieces[k]
 if not piece or job.broken then return end
 if piece.final or k>=#job.pieces then
  if not job.committed then scene.digCarveAhead(job) end
  return
 end
 if (job.stageAhead or 0)>=k then return end
 job.stageAhead=k
 table.insert(dig.csg,{generation=dig.generation,ids={},parts=piece.parts,queuedAt=os.clock()})
 table.insert(dig.stageParts,{ids=job.ids,parts=piece.parts})
 scene.digCarveLoop(dig)
end
-- `damage`: the work this job will surely take within the carve lead. When
-- that reaches the next piece's share, carve it now.
function scene.digAhead(job,damage)
 if job.broken or not job.pieces or job.maxHp<=0 then return end
 -- An early type's cells go as soon as it is on station (DigCube.STYLES).
 if job.style and job.style.early then scene.digCarvePiece(job);return end
 local piece=job.pieces[job.stage+1]
 if not piece then return end
 local hpAt=job.maxHp*(1-math.min(1,piece.at))
 if job.hp-damage<=hpAt+1e-6 then scene.digCarvePiece(job) end
end
-- A job's MiningShot record: marked as a dig shot, with a Debris safety net.
function scene.digTrack(job,node,life,grade)
 if not node then return nil end
 node:SetAttribute('Dig',true)
 if grade then node:SetAttribute('Grade',grade) end
 Debris:AddItem(node,life)
 job.nodes=job.nodes or {};table.insert(job.nodes,node);job.node=node
 return node
end
-- Shot roles hover low over one cell. Ballcaster charges one ball (longer
-- for a harder cell) and pops the cell in one hit; Needler streams darts
-- that wear it down, then works on to a neighbour.
function scene.digShotStep(d,p,job,dt)
 local dig=job.ch or scene.dig;local style=job.style;local shot=style.shot
 local goal=job.contact+Vector3.new(0,shot.hover,0)
 move(d,goal,dt)
 if not job.lockAt then
  if (d.pos-goal).Magnitude>1 then d.state='Travel';d.mining=false;d.warmAt=nil;return end
  job.lockAt=now
  local rested=now-(d.lastBeamAt or -math.huge)>scene.FIRST_CHARGE_REST
  if style.shape=='Ball' or style.shape=='Star' then
   job.charge=math.clamp(job.hp/(d.stats.miningDPS*(DigCube.TIER_POWER and DigCube.power(style) or 1)*shot.chargeDiv),shot.chargeMin,shot.chargeMax)+(rested and shot.rested or 0)
   job.from=d.pos-Vector3.new(0,1.1,0)
   d.warmAt=now;d.digWarmFor=job.charge
   scene.digTrack(job,RoleEffects.Projectile(style.shape,job.from,job.contact,scene.digColor(style),now,job.charge,shot.flight,d.id,''),
    job.charge+shot.flight+3,math.clamp(job.charge/1.2,.7,1.4))
  else
   job.nextDart=now+(rested and shot.rested or shot.first);job.darts={}
   d.warmAt=now;d.digWarmFor=job.nextDart-now
  end
 end
 if not job.carveChecked and now>=job.lockAt+.25 then job.carveChecked=true;scene.digCarveAhead(job) end
 if style.shape=='Ball' or style.shape=='Star' then
  local launchAt=job.lockAt+job.charge
  -- The rock does not react to a charge (owner, Nov 22: rocks were slowly
  -- breaking while the drone charged): nothing touches it until the ball lands.
  if now<launchAt then d.state='Warmup';d.mining=false;d.digProgress=0;return end
  d.state='SpecialMine';d.mining=false;d.digProgress=0;d.lastBeamAt=now
  if not job.launched then
   job.launched=true
   local impulse=Feel.gunImpulse('Ballcaster',job.from,job.contact,d.flightMass)
   d.velocity+=impulse
   d.model:SetAttribute('FlightImpulse',impulse);d.model:SetAttribute('FlightImpulseAt',now)
  end
  if now<launchAt+shot.flight then return end
  if job.node then RoleEffects.ProjectileContact(job.node,job.contact,Vector3.yAxis,true,true,false,now) end
  job.hp=0
  scene.digBreak(job,d,p)
  scene.digRecover(d,shot.recover)
  return
 end
 -- Needler: resolve the darts that reach the rock this tick, oldest first.
 local layer=dig.cube.cells[job.ids[1]].layer
 while job.darts[1] and now>=job.darts[1].at do
  local dart=table.remove(job.darts,1)
  job.hp-=d.stats.miningDPS*shot.interval*DigCube.power(style)*(layer>=shot.deepLayer and shot.deepPower or 1)
  if dart.node then RoleEffects.ProjectileContact(dart.node,dart.point,Vector3.yAxis,true,job.hp<=0,false,now) end
  if job.hp<=0 then break end
 end
 d.digProgress=math.clamp(1-job.hp/job.maxHp,0,1)
 if job.hp<=0 then
  d.digLastCell=job.ids[1];d.digLastChunk=dig
  scene.digBreak(job,d,p)
  return
 end
 if now>=job.nextDart and #job.darts<shot.maxLive then
  job.fired=true;d.lastBeamAt=now
  local from=d.pos-Vector3.new(0,.6,0)
  local point=job.contact+Vector3.new((dig.random:NextNumber()-.5)*.7,0,(dig.random:NextNumber()-.5)*.7)
  local node=scene.digTrack(job,RoleEffects.Projectile('Dart',from,point,scene.digColor(style),now,shot.windup,shot.flight,d.id,''),shot.windup+shot.flight+3)
  table.insert(job.darts,{at=now+shot.windup+shot.flight,node=node,point=point})
  local impulse=Feel.gunImpulse('Needler',from,point,d.flightMass)
  d.velocity+=impulse
  d.model:SetAttribute('FlightImpulse',impulse);d.model:SetAttribute('FlightImpulseAt',now)
  job.nextDart=math.max(job.nextDart+shot.interval,now+shot.interval*.5)
 end
 d.mining=false;d.state=job.fired and 'SpecialMine' or 'Warmup'
end
-- Charger: hover, wind up, power-dive into the chunk, hold, recover; each
-- slam takes a big bite and shakes loose a share of nearby crewmates' cuts.
-- Only the Windup and Dive beats are emitted (an Impact record would spawn
-- the field crater stand-in).
function scene.digSlamStep(d,p,job,dt)
 local style=job.style;local cfg=style.slam
 local slam=job.slam
 if not slam then slam={phase='Travel',phaseAt=now};job.slam=slam end
 local hover=job.contact+Vector3.new(0,cfg.hover,0)
 slam.impact=job.contact+Vector3.new(0,cfg.clear,0)
 local area=DigCube.chunkArea((job.ch or scene.dig).cube,job.ids)
 local diameter=math.clamp(2*math.sqrt(area/math.pi),3,9)
 d.digProgress=math.clamp(1-job.hp/job.maxHp,0,1)
 if slam.phase=='Travel' then
  d.state='Travel';d.mining=false;move(d,hover,dt)
  if (d.pos-hover).Magnitude>1.5 then return end
  slam.phase='Windup';slam.phaseAt=now;d.breaker=slam;d.state='BreakerWindup'
  -- The heavy lift (Feel.heavyLift): published so every client draws the same rise.
  slam.liftFrom=d.pos;slam.liftTo=job.contact+Vector3.new(0,cfg.lift,0);slam.liftFor=cfg.windup;slam.diveDuration=cfg.dive
  d.warmAt=now;d.digWarmFor=cfg.windup
  scene.digAhead(job,d.stats.miningDPS*DigCube.power(style)*(cfg.windup+cfg.dive+cfg.hold+cfg.recover))
  publishBreakerPhase(d,slam)
  RoleEffects.BreakerPhase(d.pos,job.contact,'Windup',diameter)
  return
 end
 d.breaker=slam;d.mining=false
 if slam.phase=='Windup' then
  d.state='BreakerWindup'
  d.pos,d.velocity=Feel.heavyLift(slam.liftFrom or d.pos,slam.liftTo or job.contact+Vector3.new(0,cfg.lift,0),now-slam.phaseAt,cfg.windup)
  d.goal=d.pos;d.intentGoal=d.pos
  if now-slam.phaseAt<cfg.windup then return end
  slam.phase='Dive';slam.phaseAt=now;slam.diveStart=d.pos;slam.liftFrom=nil;slam.liftTo=nil;d.state='BreakerDive'
  publishBreakerPhase(d,slam)
  RoleEffects.BreakerPhase(d.pos,job.contact,'Dive',diameter)
  return
 end
 if slam.phase=='Dive' then
  d.state='BreakerDive';d.goal=slam.impact;d.intentGoal=slam.impact
  d.pos,d.velocity=Feel.powerDive(slam.diveStart,slam.impact,now-slam.phaseAt,cfg.dive)
  if now-slam.phaseAt<cfg.dive then return end
  d.pos=slam.impact;d.velocity=Vector3.zero
  slam.phase='Impact';slam.phaseAt=now;d.state='BreakerImpact';d.lastBeamAt=now
  d.contactSerial=(d.contactSerial or 0)+1;d.contactAt=now;d.impactSerial=(d.impactSerial or 0)+1;d.impactAt=now
  publishBreakerPhase(d,slam)
  -- One slam does a whole cycle's work (windup+dive+hold+recover).
  job.hp-=d.stats.miningDPS*DigCube.power(style)*(cfg.windup+cfg.dive+cfg.hold+cfg.recover)
  scene.digQuake(d,p,job)
  scene.digChips(job,d,p)
  d.digProgress=math.clamp(1-job.hp/job.maxHp,0,1)
  if job.hp<=0 then
   scene.digBreak(job,d,p)
   -- Keep the slam's hold and recover after the final break too.
   scene.digRecover(d,cfg.hold+cfg.recover)
   d.slamRecover={at=now,impact=slam.impact,hover=job.contact+Vector3.new(0,cfg.hover,0),hold=cfg.hold,diveStart=slam.diveStart}
  end
  return
 end
 if slam.phase=='Impact' then
  d.state='BreakerImpact';d.pos=slam.impact;d.velocity=Vector3.zero;d.goal=slam.impact;d.intentGoal=slam.impact
  if now-slam.phaseAt<cfg.hold then return end
  slam.phase='Recover';slam.phaseAt=now;d.state='BreakerRecover'
  publishBreakerPhase(d,slam)
  return
 end
 d.state='BreakerRecover';move(d,hover,dt)
 if now-slam.phaseAt>=cfg.recover then slam.phase='Travel';slam.phaseAt=now;publishBreakerPhase(d,slam) end
end
-- Charger quake: a slam shakes a share of the work off every crewmate's
-- beam or slam cut nearby (at most once per `every` seconds each).
function scene.digQuake(d,p,job)
 local q=job.style.quake
 for _,o in ipairs(p.drones) do
  local other=o.digJob
  if o~=d and other and (other.kernel=='beam' or other.kernel=='slam') and now>=(other.quakeAt or 0) and other.contact and (other.contact-job.contact).Magnitude<=q.radius then
   other.hp-=q.share*other.maxHp;other.quakeAt=now+q.every
  end
 end
end
-- Volley roles (Ramiel, Nomad) hover high over a cluster of exposed cells,
-- charge one shot and break the whole cluster in one op (seed first).
function scene.digVolleyStep(d,p,job,dt)
 local dig=job.ch or scene.dig;local cube=dig.cube;local style=job.style;local v=style.volley
 local goal=job.contact+Vector3.new(0,v.hover,0)
 move(d,goal,dt)
 if not job.lockAt then
  if (d.pos-goal).Magnitude>1.5 then d.state='Travel';d.mining=false;d.warmAt=nil;return end
  job.lockAt=now;job.from=d.pos
  d.warmAt=now;d.digWarmFor=v.charge
  local node
  if style.shape=='Prism' then
   node=RoleEffects.Projectile('Prism',job.from,job.contact,scene.digColor(style),now,v.charge,v.flight,d.id,'',nil,v.beamHold)
  else
   node=RoleEffects.Projectile('Nomad',job.from,job.contact,scene.digColor(style),now,v.charge,v.flight,d.id,'',nil,nil,nil,job.contact.Y)
  end
  scene.digTrack(job,node,v.charge+v.flight+(v.beamHold or 0)+3)
 end
 if not job.carveChecked and now>=job.lockAt+.25 then job.carveChecked=true;scene.digCarveAhead(job) end
 local launchAt=job.lockAt+v.charge
 -- Untouched while charging; the beam burns it from contact to the break.
 if now<launchAt then d.state='Warmup';d.mining=false;d.digProgress=0;return end
 d.state='SpecialMine';d.mining=false;d.lastBeamAt=now
 d.digProgress=job.contactAt and math.clamp((now-job.contactAt)/math.max(.05,v.breakDelay),0,1) or 0
 if now<launchAt+v.flight then return end
 if not job.contactAt then
  job.contactAt=now
  if style.shape=='Prism' then
   local seed=cube.cells[job.ids[1]]
   local hits,reach={},3
   for i,id in ipairs(job.ids) do
    local c=cube.cells[id]
    reach=math.max(reach,math.sqrt((c.cx-seed.cx)^2+(c.cz-seed.cz)^2)+c.radius)
    if i>1 and #hits<3 then table.insert(hits,{point=dig.origin+Vector3.new(c.cx,c.y1,c.cz),normal=Vector3.yAxis}) end
   end
   RoleEffects.PrismContact(job.node,job.from,job.contact,{point=job.contact,normal=Vector3.yAxis},hits,now,Vector3.yAxis,job.contact,math.min(reach,v.radius))
  else
   RoleEffects.NomadContact(job.node,job.contact,job.contact,v.blastRadius,now)
  end
 end
 if now<job.contactAt+v.breakDelay then return end
 job.hp=0
 scene.digBreak(job,d,p)
 scene.digRecover(d,v.recover)
end
-- A Lancer pulse's bite: its share of the chunk, but never more than the
-- drone's own mining power over the interval (so harder rock takes more
-- pulses, owner Nov 22: "should not melt through them super fast").
function scene.digPulseBite(job,d)
 local cfg=job.style.pulse
 return math.min(job.maxHp*cfg.bite,d.stats.miningDPS*DigCube.power(job.style)*cfg.interval*1.1)
end
-- Lancer (the owner's pulse-laser reference): hover, charge, then a short
-- punchy pulse every interval; each pulse bites a fixed share of the chunk
-- (published as MinePulseSerial/MinePulseAt; no continuous beam).
function scene.digPulseStep(d,p,job,dt)
 local cfg=job.style.pulse
 local goal=job.contact+Vector3.new(0,cfg.hover,0)
 move(d,goal,dt)
 if not job.lockAt then
  if (d.pos-goal).Magnitude>1.5 then d.state='Travel';d.mining=false;d.warmAt=nil;return end
  job.lockAt=now
  local rested=now-(d.lastBeamAt or -math.huge)>scene.FIRST_CHARGE_REST
  job.nextPulse=now+cfg.charge+(rested and .4 or 0)
  d.warmAt=now;d.digWarmFor=job.nextPulse-now
 end
 do
  local due=math.max(0,math.floor((now+scene.digCarveLead()-job.nextPulse)/cfg.interval)+1)
  scene.digAhead(job,scene.digPulseBite(job,d)*due)
 end
 d.mining=false;d.digProgress=math.clamp(1-job.hp/job.maxHp,0,1)
 if now<job.nextPulse then d.state=job.pulses and 'Mine' or 'Warmup';return end
 job.nextPulse=math.max(job.nextPulse+cfg.interval,now+cfg.interval*.5)
 job.pulses=(job.pulses or 0)+1
 d.state='Mine';d.lastBeamAt=now
 d.minePulseSerial+=1;d.minePulseAt=now;d.minePulseTargetId='dig:'..job.key;d.digDirty=true
 job.hp-=scene.digPulseBite(job,d)
 scene.digChips(job,d,p)
 d.digProgress=math.clamp(1-job.hp/job.maxHp,0,1)
 if job.hp<=0 then scene.digBreak(job,d,p) end
end
-- The last piece of a job breaks. Gems (spec §2): the cells breaking now
-- that hold a secret gem reveal it; a gem cell seals (stays, cracked and
-- glowing, until its owner jumps on it): every one, no cap (owner, Nov 22:
-- drones never break gems open). Treasure always
-- seals. Ops: the break ('', E<sealed ids> or C<seq>), then one K per
-- sealed cell. Returns how many cells sealed.
function scene.digBreak(job,d,p)
 local dig=job.ch or scene.dig;local cube=dig.cube
 if job.broken then return 0 end
 job.broken=true
 if d.digJob==job then scene.digDrop(d);d.digPickAt=0;d.digProgress=0 end
 local style=job.style or DigCube.style(d.role)
 local code=job.code or style.code
 local cells={}
 for _,id in ipairs(job.left or job.ids) do
  if not cube.removed[id] and not (cube.sealed and cube.sealed[id]) then table.insert(cells,id) end
 end
 if #cells==0 then return 0 end
 -- The pickaxe can break the first cell of a chunk before any drone has
 -- rendered it: its rock must be there for the cut (scene.digCarve skips a
 -- chunk with no rock, and the hole then never opened).
 if not dig.rendered and dig.ready then scene.digRender(dig) end
 local layer=cube.cells[cells[1]].layer
 local cx,cz=DigCube.chunkCenter(cube,cells)
 local found={}
 for _,id in ipairs(cells) do
  local g=dig.gems[id]
  if g then table.insert(found,{id=id,tier=g.tier,count=g.count or 1,treasure=g.treasure==true}) end
 end
 -- The first break into a new layer always pays: its farthest cell (not
 -- already carved ahead) holds a gem of that layer's tier.
 -- Only a cell that is still whole: every gem seals for its owner to jump
 -- on (owner, Nov 22). If all were carved ahead, the next break in the
 -- layer gets it.
 if layer>(dig.deepest or 1) and not DigCube.LAYER_GEM then dig.deepest=layer
 elseif layer>(dig.deepest or 1) then
  if #found==0 then
   local best,score=nil,-math.huge
   for _,id in ipairs(cells) do
    local c=cube.cells[id]
    local s=(c.cx-cx)^2+(c.cz-cz)^2
    if not dig.carved[id] and s>score then best,score=id,s end
   end
   if best then
    dig.deepest=layer
    table.insert(found,{id=best,tier=DigCube.layerTier(layer),count=1,treasure=false})
   end
  else dig.deepest=layer end
 end
 -- Starforge: a chance at one tier up for every gem it finds.
 if style.forge then
  for _,g in ipairs(found) do if dig.random:NextNumber()<style.forge then g.tier=math.min(#DigCube.ORES,g.tier+1) end end
 end
 table.sort(found,function(a,b)
  if a.treasure~=b.treasure then return a.treasure end
  if a.tier~=b.tier then return a.tier>b.tier end
  return a.id<b.id
 end)
 local live=0
 for _,g in pairs(dig.geodes) do if g.owner==d.owner then live+=1 end end
 local sealed,sealedSet,immediate={},{},0
 for _,g in ipairs(found) do
  dig.gems[g.id]=nil
  local c=cube.cells[g.id]
  local volume=DigCube.cellVolume(cube,g.id)
  -- Owner, Nov 22: drones never break a gem open; the player jumps on it.
  -- Every gem seals (no per-break or per-player cap). Only a cell already
  -- carved away (never a gem cell in practice) bursts out.
  if DigCube.SEAL_GEMS and not dig.carved[g.id] then
   table.insert(sealed,g.id);sealedSet[g.id]=g.tier;live+=1
   dig.geodes[g.id]={id=g.id,tier=g.tier,treasure=g.treasure,count=g.count,owner=d.owner,p=p,at=now,volume=volume,ch=dig}
   cube.sealed=cube.sealed or {};cube.sealed[g.id]=true
  else
   -- The drone breaks it open (owner, Nov 23): the gems fly out with the
   -- break, in a fountain, for the player to catch.
   immediate=math.max(immediate,g.tier)
   local top=dig.origin+Vector3.new(c.cx,c.y1+.6,c.cz)
   for k=1,g.count do
    table.insert(dig.pending,{at=now+.1+(k-1)*.15,p=p,owner=d.owner,tier=g.tier,volume=volume,position=top+Vector3.new(0,k*.3,0),high=not DigCube.SEAL_GEMS})
   end
  end
 end
 local broken={}
 for _,id in ipairs(cells) do
  if not sealedSet[id] then
   table.insert(broken,id)
   if DigCube.remove(cube,id) then dig.recent[id]=now end
  end
 end
 local ids=#cells==#job.ids and job.ids or cells
 if #broken>0 then
  local flag,arg=nil,nil
  if #sealed>0 then
   local list=table.clone(sealed);table.sort(list)
   flag,arg='E',DigCube.key(list)
  elseif job.seq then flag,arg='C',job.seq end
  table.insert(dig.ops,DigCube.formatOp(ids,code,immediate,flag,arg))
 end
 for _,id in ipairs(sealed) do table.insert(dig.ops,DigCube.formatOp({id},code,sealedSet[id],'K')) end
 if #broken>0 then
  local fallen=scene.digCollapse(broken,code,p,d.owner,dig)
  local edge=table.clone(broken)
  for _,id in ipairs(fallen) do table.insert(edge,id) end
  scene.digSpill(dig,edge,code,p,d.owner)
 end
 scene.digMark(dig)
 if #sealed>0 then scene.digPublishGeodes(dig) end
 -- The cut: whatever was not already carved ahead.
 local carve={}
 for _,id in ipairs(broken) do if dig.carved[id] then dig.carved[id]=nil else table.insert(carve,id) end end
 if #carve>0 then
  table.insert(dig.csg,{generation=dig.generation,ids=carve,queuedAt=os.clock()})
  scene.digCarveLoop(dig)
 end
 for i=#dig.stageParts,1,-1 do
  local all=true
  for _,id in ipairs(dig.stageParts[i].ids) do if not cube.removed[id] then all=false;break end end
  if all then table.remove(dig.stageParts,i) end
 end
 scene.crewBreak(d.owner)
 local rest=#broken>0 and broken or cells
 local _,lx,lz=DigCube.chunkArea(cube,rest)
 local _,floor=DigCube.contact(cube,rest)
 local center=dig.origin+Vector3.new(lx,floor+1,lz)
 if cells[1] and cube.cells[cells[1]] then scene.orderTick(p,'dig',#cells,{layer=cube.cells[cells[1]].layer,ring=(DigCube.groundOre(center.X,center.Z)),ground=scene.groundName(center.X,center.Z)}) end
 if style.rockCarry==false and style.noRock then
  -- (A Nebula's or Comet's crater, DigCube MeteorHold: its rock hangs in
  -- the air first; scene.meteorFall makes the rubble when it comes down.)
 elseif style.rockCarry==false then
  -- Strikers and Chargers: rock comes out right away, bigger chunks drop
  -- more (less what the earlier stages already paid).
  local volume=job.volume or DigCube.volume(cube,job.ids)
  scene.digRock(p,d.owner,cells,math.max(1,(job.rock or DigCube.rockDrops(volume))-(job.rockPaid or 0)),center,nil,dig)
 elseif #broken>0 then
  scene.digPayRock(d,p,job,DigCube.volume(cube,broken)*(1-(job.volFrac or 0)),center)
 end
 if #broken>0 then
  if style.brittle then scene.digBrittle(job,broken) end
  if style.chain and not job.link then scene.digChain(job,d,p,broken) end
 end
 if style.hints then scene.digHint(d,cells,dig) end
 -- (The item loop: now and then an item pops out of the rock, Items.)
 if #broken>0 and p then scene.itemRoll(p,d,center,dig) end
 return #sealed
end
-- Frostbite: the cells around and under a break turn brittle for a while
-- (every drone cuts them for .6 of their HP, and prefers them).
function scene.digBrittle(job,broken)
 local dig=job.ch or scene.dig;local cube=dig.cube;local cfg=job.style.brittle
 for _,id in ipairs(broken) do
  for pass=1,2 do
   for _,n in ipairs(pass==1 and cube.cells[id].neighbors or DigCube.below(cube,id)) do
    if not cube.removed[n] and not (cube.sealed and cube.sealed[n]) then dig.brittle[n]=now+cfg.life end
   end
  end
 end
 local ids={}
 for id in pairs(dig.brittle) do table.insert(ids,id) end
 if #ids>cfg.max then
  table.sort(ids,function(a,b) local x,y=dig.brittle[a],dig.brittle[b];if x~=y then return x>y end;return a<b end)
  for i=cfg.max+1,#ids do dig.brittle[ids[i]]=nil end
 end
 scene.digPublishBrittle(dig)
end
-- The holder's Brittle attribute: 'id;id;...' of the cells still brittle.
function scene.digPublishBrittle(dig)
 dig=dig or scene.dig;local ids={}
 for id,t in pairs(dig.brittle) do
  if t>now and not dig.cube.removed[id] then table.insert(ids,id) else dig.brittle[id]=nil end
 end
 table.sort(ids)
 local s=table.concat(ids,';')
 if dig.holder:GetAttribute('Brittle')~=s then dig.holder:SetAttribute('Brittle',s) end
end
-- Resonator: a break rings on into up to `links` small neighbours, one
-- after another (scene.digChainStep breaks each as a C<n> op).
function scene.digChain(job,d,p,broken)
 local dig=job.ch or scene.dig;local cube=dig.cube;local cfg=job.style.chain
 local seen,list={},{}
 for _,id in ipairs(broken) do
  for _,n in ipairs(cube.cells[id].neighbors) do
   local c=cube.cells[n]
   if not seen[n] and not cube.removed[n] and not (cube.sealed and cube.sealed[n]) and not dig.claimed[n] and c.area<=cfg.maxArea then
    seen[n]=true;table.insert(list,{id=n,d=(c.cx-job.cx)^2+(c.cz-job.cz)^2})
   end
  end
 end
 table.sort(list,function(a,b) if a.d~=b.d then return a.d<b.d end;return a.id<b.id end)
 local taken={}
 for id in pairs(dig.claimed) do taken[id]=true end
 for id in pairs(dig.geodes) do taken[id]=true end
 local n,hp=0,0
 dig.chainSerial=(dig.chainSerial or 0)+1
 for _,e in ipairs(list) do
  if n>=cfg.links then break end
  local h=cube.cells[e.id].hp*scene.digHpMul(e.id,dig)
  if hp+h<=cfg.budget*job.maxHp and DigCube.diggable(cube,e.id,taken) then
   n+=1;hp+=h;taken[e.id]=true
   table.insert(dig.chains,{at=now+cfg.gap*n,id=e.id,d=d,p=p,n=n,group=dig.chainSerial})
  end
 end
end
-- Due chain links break as single-cell Resonator jobs, re-checked first; a
-- link that seals a gem stops the rest of its chain.
function scene.digChainStep(dig)
 dig=dig or scene.dig;local cube=dig.cube
 local i=1
 while i<=#dig.chains do
  local link=dig.chains[i]
  if now<link.at then i+=1 else
   table.remove(dig.chains,i)
   local id,d=link.id,link.d
   local ok=drones[d.id]==d and d.hp>0 and not cube.removed[id] and not (cube.sealed and cube.sealed[id]) and not dig.claimed[id] and not dig.geodes[id]
   if ok then
    local taken={}
    for cid in pairs(dig.claimed) do taken[cid]=true end
    for gid in pairs(dig.geodes) do taken[gid]=true end
    ok=DigCube.diggable(cube,id,taken)
   end
   if ok then
    local style=DigCube.STYLES.Resonator;local c=cube.cells[id]
    local job={ch=dig,generation=dig.generation,ids={id},left={id},key=tostring(id),code=style.code,style=style,kernel='beam',cx=c.cx,cz=c.cz,hp=0,maxHp=c.hp,
     volume=DigCube.cellVolume(cube,id),volFrac=0,rock=0,rockPaid=0,seq=link.n,link=true}
    if scene.digBreak(job,d,link.p)>0 then
     for k=#dig.chains,1,-1 do if dig.chains[k].group==link.group then table.remove(dig.chains,k) end end
     i=1
    end
   end
  end
 end
end
-- Needler: its darts read the rock around a break. Gem cells within reach
-- glint for the owner a while: the owner's DigHints Player attribute
-- 'id:tier;...' (a Player attribute: other clients could read it; accepted).
function scene.digHint(d,cells,dig)
 dig=dig or scene.dig;local cube=dig.cube;local cfg=DigCube.STYLES.Needler.hints
 local hints=dig.hints[d.owner] or {};dig.hints[d.owner]=hints
 local count=0
 for _ in pairs(hints) do count+=1 end
 local c0=cube.cells[cells[1]]
 local y0=(c0.y0+c0.y1)*.5
 local list={}
 for id,g in pairs(dig.gems) do
  local c=cube.cells[id]
  local dist=math.sqrt((c.cx-c0.cx)^2+((c.y0+c.y1)*.5-y0)^2+(c.cz-c0.cz)^2)
  if dist<=cfg.radius and not hints[id] and not cube.removed[id] and not (cube.sealed and cube.sealed[id]) and DigCube.visible(cube,id) then
   table.insert(list,{id=id,d=dist,tier=g.tier})
  end
 end
 table.sort(list,function(a,b) if a.d~=b.d then return a.d<b.d end;return a.id<b.id end)
 for _,e in ipairs(list) do
  if count>=cfg.max then break end
  hints[e.id]={tier=e.tier,untilAt=now+cfg.life};count+=1
 end
 scene.digPublishHints(d.owner)
end
-- The owner's DigHints: 'chunk:id:tier;...' over every chunk, at most the Needler's max.
function scene.digPublishHints(owner)
 local F=scene.digField;local p=profiles[owner]
 local keys={}
 for key,ch in pairs(F.chunks) do if ch.hints[owner] then table.insert(keys,key) end end
 table.sort(keys)
 local parts={}
 local max=DigCube.STYLES.Needler.hints.max
 for _,key in ipairs(keys) do
  local hints=F.chunks[key].hints[owner]
  local ids={}
  for id in pairs(hints) do table.insert(ids,id) end
  table.sort(ids)
  for _,id in ipairs(ids) do
   if #parts>=max then break end
   table.insert(parts,key..':'..id..':'..hints[id].tier)
  end
 end
 local s=table.concat(parts,';')
 if p and p.player.Parent and p.player:GetAttribute('DigHints')~=s then p.player:SetAttribute('DigHints',s) end
end
-- Every half second: expire hints (and hints whose gem is gone) and
-- brittle cells, on every chunk.
function scene.digHintStep()
 local F=scene.digField
 if now<(F.hintAt or 0) then return end
 F.hintAt=now+.5
 for _,dig in pairs(F.chunks) do
  if dig.ready then
   local cube=dig.cube
   for owner,hints in pairs(dig.hints) do
    local changed=false
    for id,h in pairs(hints) do
     if now>=h.untilAt or not dig.gems[id] or cube.removed[id] or (cube.sealed and cube.sealed[id]) then hints[id]=nil;changed=true end
    end
    if not profiles[owner] then dig.hints[owner]=nil elseif changed then scene.digPublishHints(owner) end
   end
   if next(dig.brittle) or (dig.holder:GetAttribute('Brittle') or '')~='' then scene.digPublishBrittle(dig) end
  end
 end
end
-- Sealed gem cells, replicated as "id:tier:owner;..." on the cube holder.
function scene.digPublishGeodes(dig)
 dig=dig or scene.dig
 local list={}
 for id,g in pairs(dig.geodes) do table.insert(list,id..':'..g.tier..':'..g.owner..':'..(g.treasure and 1 or 0)) end
 table.sort(list)
 dig.holder:SetAttribute('Geodes',table.concat(list,';'))
end
-- Its owner landing on a sealed cell from a jump opens it: the cell breaks
-- (ops flag G, or X for a treasure pocket) and the gem flies out. The owner's
-- client sees its own landing first: it freezes the game that same frame
-- (the freeze is the pause) and asks with 'DigOpen'. The server's own check
-- below is the fallback. The gem launches GEODE_LAUNCH after the request,
-- about when the client's 12-frame freeze ends (it was sent a moment before).
local GEODE_LAUNCH=.08 -- the client's freeze is 8 frames
local GEODE_LANDING=8 -- downward speed (studs/s) that counts as landing from a jump
-- No regular cell floats (DigCube.collapse; sealed gem cells may): whatever
-- the removed cells left with nothing under its middle breaks with them, in
-- the same breaker's style (its rubble), pays its rock to the same player,
-- and a secret gem in it bursts out to that player.
function scene.digCollapse(seeds,code,p,owner,dig)
 dig=dig or scene.dig;local cube=dig.cube
 local fallen=DigCube.collapse(cube,seeds)
 if #fallen==0 then return fallen end
 scene.digFall(fallen,code,p,owner,dig)
 return fallen
end
-- Cells already taken out of the cube (a collapse, a seam spill): their
-- op, any gems they held (a fountain for `p`), their cut and their rock.
function scene.digFall(fallen,code,p,owner,dig)
 local cube=dig.cube
 local tier=0
 for _,id in ipairs(fallen) do
  dig.recent[id]=now
  local c=cube.cells[id]
  local top=dig.origin+Vector3.new(c.cx,c.y1+.6,c.cz)
  local gem=dig.gems[id]
  local gp,gowner,gtier,gcount=p,owner,0,0
  if gem then
   dig.gems[id]=nil
   gtier,gcount=gem.tier,gem.count or 1
  end
  if gtier>0 and gp then
   tier=math.max(tier,gtier)
   local volume=DigCube.cellVolume(cube,id)
   for k=1,gcount do
    table.insert(dig.pending,{at=now+.1+(k-1)*.15,p=gp,owner=gowner,tier=gtier,volume=volume,position=top+Vector3.new(0,k*.3,0),high=false})
   end
  end
 end
 table.insert(dig.ops,DigCube.formatOp(fallen,code,tier))
 scene.digMark(dig)
 local carve={}
 for _,id in ipairs(fallen) do if dig.carved[id] then dig.carved[id]=nil else table.insert(carve,id) end end
 if #carve>0 then
  table.insert(dig.csg,{generation=dig.generation,ids=carve,queuedAt=os.clock()})
  scene.digCarveLoop(dig)
 end
 if p and owner then
  local _,lx,lz=DigCube.chunkArea(cube,fallen)
  local _,floor=DigCube.contact(cube,fallen)
  scene.digRock(p,owner,fallen,math.max(1,DigCube.rockDrops(DigCube.volume(cube,fallen))),dig.origin+Vector3.new(lx,floor+1,lz),nil,dig)
 end
end
-- Seams between chunks (owner, Nov 26: "avoid the formation of flat walls
-- like these"). Each chunk's cells are cut to its 88-stud square, so a
-- chunk dug a layer deeper than its neighbour left one long straight cliff
-- along the whole border, every layer stacked in the same plane. A cut
-- that reaches the border now carries on across it: the neighbour's cells
-- of the same layer that sit mostly against the cut cells' border edges
-- (SPILL_SHARE of their own edge) go too, when they can be dug. Only one
-- step across (spilled cells do not spill back), so it never runs along a
-- seam; what is left of the seam is a short cell-length step like any
-- other crater wall.
local SPILL_SIDE={[-1]={0,-1,-3},[-2]={1,0,-4},[-3]={0,1,-1},[-4]={-1,0,-2}}
local SPILL_SHARE=.5
function scene.digSpill(dig,ids,code,p,owner)
 local cube=dig.cube
 if not cube or not dig.i then return end
 local F=scene.digField
 local want,order={},{}
 for _,id in ipairs(ids) do
  local c=cube.cells[id]
  if c and c.boundary then
   local n=#c.poly
   for k=1,n do
    local m=SPILL_SIDE[c.labels[k]]
    if m then
     local a,b=c.poly[k],c.poly[k%n+1]
     local axis=m[1]==0 and 1 or 2 -- a south/north edge runs along x
     local s0,s1=math.min(a[axis],b[axis]),math.max(a[axis],b[axis])
     local key=DigCube.chunkKey(dig.i+m[1],dig.j+m[2])
     local other=F.chunks[key]
     if s1-s0>.2 and other and other~=dig and other.ready and other.cube and not other.dropped and not scene.digBlocked(other.i,other.j) then
      local entry=want[key]
      if not entry then entry={ch=other,ids={},set={}};want[key]=entry;table.insert(order,key) end
      local oc=other.cube
      local layer=oc.layers[c.layer]
      for _,oid in ipairs(layer and layer.cells or {}) do
       local o=oc.cells[oid]
       if o.boundary and not entry.set[oid] and not oc.removed[oid] then
        local on=#o.poly
        for q=1,on do
         if o.labels[q]==m[3] then
          local u,v=o.poly[q],o.poly[q%on+1]
          local t0,t1=math.min(u[axis],v[axis]),math.max(u[axis],v[axis])
          if t1-t0>.2 and math.min(s1,t1)-math.max(s0,t0)>=(t1-t0)*SPILL_SHARE then
           entry.set[oid]=true;table.insert(entry.ids,oid)
          end
          break
         end
        end
       end
      end
     end
    end
   end
  end
 end
 for _,key in ipairs(order) do
  local entry=want[key];local other=entry.ch;local oc=other.cube
  local spilled={}
  table.sort(entry.ids)
  for _,oid in ipairs(entry.ids) do
   if not oc.removed[oid] and not (oc.fixed and oc.fixed[oid]) and not (oc.sealed and oc.sealed[oid])
    and not other.geodes[oid] and not other.claimed[oid] and DigCube.diggable(oc,oid) then
    DigCube.remove(oc,oid);table.insert(spilled,oid)
   end
  end
  if #spilled>0 then
   if not other.rendered then scene.digRender(other) end
   scene.digFall(spilled,code,p,owner,other)
   scene.digCollapse(spilled,code,p,owner,other)
  end
 end
end
-- Plots (DigCube.PLOT). The player's button stamps a square around them;
-- digPick keeps the crew inside it; it ends when nothing in it can be cut
-- any more and no drone is still working (or building chunks).
-- While a plot is being dug everything goes into one haul, paid out when
-- the plot is finished (no bag limit, no small sales on the way).
-- Owner, Nov 25: "you should get full of rock and have to sell". The bag
-- has its size in a plot too (it was limitless there, paid when the plot
-- ended): fill it, walk to the counter, sell, come back.
function scene.bagCapacity(p) return Ca.capacity(data(p),previewPerks(p)) end
-- The plot marker is thrown (owner, Nov 24: "a sort of object you throw
-- with an arc, and then it places the plot"): payload.point is where it
-- landed, within PLOT.throw studs of you and over the dig field.
function scene.digMarkPlot(p,payload)
 local hr=characterRoot(p)
 if not hr or not healthy(p) or p.busy or now<(p.digPlotAt or 0) then return end
 -- Owner, Nov 26: the thrown marker is now a gear upgrade, the Javelin
 -- Shovel; while it is out you cannot dig until you pick it up.
 if Shops.gearLevel(data(p),'javelin')<1 or p.shovelOut then return end
 if not scene.digActive(p) then return end
 local at=hr.Position
 local point=type(payload)=='table' and payload.point
 if typeof(point)=='Vector3' then
  local flat=Vector3.new(point.X-at.X,0,point.Z-at.Z).Magnitude
  if flat~=flat or flat>(DigCube.PLOT.throw or 48)+8 or not scene.digInside(point,4) then return end
  at=point
 else return end
 scene.digSetFlag(p,at,true)
 -- The shovel stays stuck in where it landed until you walk over to it.
 p.shovelOut=at;p.player:SetAttribute('MA_ShovelOut',at)
end
-- Owner, Nov 26: "your first dig marks an imaginary flag that the drones
-- mine around, and if you start digging outside that radius your drones
-- quietly update their flag in the bg". The flag is the plot (the crew digs
-- its square out, from the middle); planting it again says nothing and,
-- unless `thrown`, lets the crew finish what it is cutting.
function scene.digSetFlag(p,at,thrown)
 local half=Shops.gearValue(data(p),'plot')*.5
 local cx,cz=math.floor(at.X/2+.5)*2,math.floor(at.Z/2+.5)*2
 if thrown then p.digPlotAt=now+DigCube.PLOT.cooldown end
 p.digPlotSerial=(p.digPlotSerial or 0)+1
 -- A plot marked (thrown), or the first one: the crew shows "!" (it got
 -- it); a quiet move of the flag while you dig says nothing.
 local told=thrown or not p.digPlot
 -- Marking again ends the plot before it: its haul is paid out first.
 if p.digPlot then p.digPlotPay=true else p.digHaul=0 end
 p.digPlot={x0=cx-half,z0=cz-half,x1=cx+half,z1=cz+half,cx=cx,cz=cz,at=now,busyAt=now,cells={}}
 p.publishDirty=true
 p.player:SetAttribute('MA_DigPlotProgress',0);p.player:SetAttribute('MA_DigHaul',math.floor(p.digHaul or 0))
 p.player:SetAttribute('MA_DigPlot',string.format('%d,%d,%d,%d,%d',cx-half,cz-half,cx+half,cz+half,p.digPlotSerial))
 -- A throw: the crew lets go of what it was cutting and goes to it (a
 -- committed shot still lands: scene.digDrop finishes it). A dig: the crew
 -- drifts over as each drone picks its next piece.
 for _,d in ipairs(p.drones) do
  if thrown then scene.digDrop(d) end
  d.digPickAt=0
 end
 if told then scene.alertCrew(p) end
end
-- The shovel (owner, Nov 26: "when the game starts out you just start
-- digging with the shovel, and your drones then help you"). payload.point is
-- where you dug, within SHOVEL.reach of you: the open cell on top there
-- breaks (its rock goes in the bag, a gem in it flies out) and the flag
-- follows you if that was outside it.
function scene.digShovel(p,payload)
 local hr=characterRoot(p)
 if not hr or not healthy(p) or p.busy or p.shovelOut or now<(p.shovelAt or 0) then return end
 -- (A buried gem is roped out, not hit: the swing is always a rock blow.)
 if not scene.digActive(p) then return end
 local point=type(payload)=='table' and payload.point
 if typeof(point)~='Vector3' then return end
 local cfg=DigCube.SHOVEL
 local flat=Vector3.new(point.X-hr.Position.X,0,point.Z-hr.Position.Z).Magnitude
 if flat~=flat or flat>cfg.reach+1 or math.abs(point.Y-hr.Position.Y)>cfg.drop then return end
 p.shovelAt=now+cfg.cooldown
 -- Rhythm: a blow soon after the last one hits harder (DigCube.SHOVEL.combo).
 local combo=cfg.combo
 p.shovelCombo=(now-(p.shovelLastHit or -10)<=combo.window) and math.min(combo.max,(p.shovelCombo or 0)+1) or 0
 p.shovelLastHit=now
 -- (Dec 3: the pickaxe you bought, Shops.PICKS, hits that much harder.)
 local pick=Shops.pick(data(p))
 local power=(1+combo.step*p.shovelCombo)*pick.power
 local i,j=DigCube.chunkAt(point.X,point.Z)
 local dig=scene.digField.chunks[DigCube.chunkKey(i,j)]
 if not dig or not dig.ready or not dig.cube or scene.digBlocked(i,j) then return end
 local cube=dig.cube
 local lx,lz=point.X-dig.origin.X,point.Z-dig.origin.Z
 -- The cell the point is in (the client aims a little inside the face it
 -- hit), else the top cell under it; then whatever still lies over that.
 local id=DigCube.cellAtPoint(cube,lx,point.Y-dig.origin.Y,lz)
 for L=1,(id and 0 or #cube.layers) do
  local c=DigCube.cellAt(cube,L,lx,lz)
  if c and not cube.removed[c] then id=c;break end
 end
 local sd
 if not id then return end
 -- (Only when the clicked cell is held down by rock over it: then that rock.)
 for _=1,(DigCube.diggable(cube,id) and 0 or 4) do
  local over
  for _,o in ipairs(DigCube.above(cube,id)) do if not cube.removed[o] then over=o;break end end
  if not over then break end
  id=over
 end
 if (cube.fixed and cube.fixed[id]) or (cube.sealed and cube.sealed[id]) or dig.geodes[id] then return end
 -- Deep Dig (Shops.GEAR 'depth'): no deeper than you have bought.
 if cube.cells[id].layer>Shops.gearValue(data(p),'depth') then
  -- (Names the shop whose More Power is next: Shops.depthNext.)
  if now-(p.depthToldAt or -10)>4 then
   p.depthToldAt=now
   local nextPower=Shops.depthNext(data(p))
   local st=nextPower and Shops.STORE_BY_ID[nextPower.store]
   notice(p,scene.introStep(p) and 'Too deep for now. Dig the top layer.' or st and ('Too deep. More Power at the '..st.title..' digs another layer.') or 'Too deep.')
  end
  return
 end
 -- Only rock you can reach from where you stand (not the floor of a deep pit).
 local top=dig.origin.Y+cube.cells[id].y1
 if top<hr.Position.Y-cfg.drop then return end
 local c=cube.cells[id]
 scene.digSetFlagNear(p,dig.origin+Vector3.new(c.cx,0,c.cz))
 -- Several scoops a cell (DigCube.shovelHits): the cell being dug and how
 -- far along it is replicate as MA_ShovelDig ('chunk|cell|progress') for
 -- its cracks (DigCubeView).
 local key=DigCube.chunkKey(i,j)
 -- Scoops are kept per cell for a while (going back to a cell carries on).
 p.shovelCells=p.shovelCells or {}
 local cellKey=key..':'..id..':'..dig.generation
 sd=p.shovelCells[cellKey]
 if not sd or now-sd.at>cfg.forget then
  sd={key=key,id=id,generation=dig.generation,hits=0,need=DigCube.shovelHits(cube,id),at=now}
  p.shovelCells[cellKey]=sd
 end
 for k,v in pairs(p.shovelCells) do if now-v.at>cfg.forget then p.shovelCells[k]=nil end end
 p.shovelDig=sd
 sd.hits+=power;sd.at=now
 if sd.hits<sd.need-1e-6 then
  p.player:SetAttribute('MA_ShovelDig',string.format('%s|%d|%.3f|%d',key,id,sd.hits/sd.need,sd.need))
  return
 end
 p.shovelDig=nil;p.shovelCells[cellKey]=nil;p.player:SetAttribute('MA_ShovelDig',nil)
 local style=DigCube.STYLES.Shovel
 local digger={owner=p.player.UserId,role=style.role,id='shovel'..p.player.UserId}
 p.tutorialDug=true
 local ids,burst=scene.pickCells(p,dig,id,pick)
 scene.digBreak({ch=dig,ids=ids,left=table.clone(ids),style=style,code=style.code},digger,p)
 if burst and #burst>0 then
  local blast=DigCube.STYLES.Blast or style
  scene.digBreak({ch=dig,ids=burst,left=table.clone(burst),style=blast,code=blast.code},{owner=digger.owner,role=blast.role,id=digger.id},p)
  p.player:SetAttribute('MA_PickBurst',now)
 end
end
-- A pickaxe's break (Shops.PICKS): the cell, the cells its shape takes with
-- it on the same layer, and every `every`th break a burst of everything
-- within `burst` studs (returned apart: it breaks with the Blast look).
-- Only rock the pickaxe could take on its own: open on top, not a geode,
-- not sealed, no deeper than Deep Dig allows.
scene.PICK_SHAPES={
 one={},
 cross={{6.5,0},{-6.5,0},{0,6.5},{0,-6.5}},
 ring={{6.5,0},{-6.5,0},{0,6.5},{0,-6.5},{4.6,4.6},{-4.6,4.6},{4.6,-4.6},{-4.6,-4.6}},
}
do
 local wide=table.clone(scene.PICK_SHAPES.ring)
 for k=0,11 do local a=k*math.pi/6;table.insert(wide,{math.cos(a)*12,math.sin(a)*12}) end
 scene.PICK_SHAPES.wide=wide
end
function scene.pickCells(p,dig,id,pick)
 local cube=dig.cube
 local c=cube.cells[id]
 local depth=Shops.gearValue(data(p),'depth')
 local seen={[id]=true}
 local function take(x,z,list)
  local o=DigCube.cellAt(cube,c.layer,x,z)
  if not o or seen[o] or cube.removed[o] or dig.geodes[o] then return end
  if (cube.fixed and cube.fixed[o]) or (cube.sealed and cube.sealed[o]) then return end
  if cube.cells[o].layer>depth or not DigCube.diggable(cube,o) then return end
  seen[o]=true;table.insert(list,o)
 end
 local ids={id}
 for _,off in ipairs(scene.PICK_SHAPES[pick.shape] or {}) do take(c.cx+off[1],c.cz+off[2],ids) end
 local burst
 if pick.every then
  p.pickBreaks=(p.pickBreaks or 0)+1
  local left=pick.every-p.pickBreaks%pick.every
  p.player:SetAttribute('MA_PickCount',left%pick.every)
  if p.pickBreaks%pick.every==0 then
   burst={}
   -- The pick's beat (Shops.PICK_BEATS): its shape of breaks, ahead of you
   -- along the blow, at most PICK_BEAT_MAX cells.
   local hr=characterRoot(p)
   local at=dig.origin+Vector3.new(c.cx,0,c.cz)
   local dir=hr and Vector3.new(at.X-hr.Position.X,0,at.Z-hr.Position.Z) or Vector3.zero
   if dir.Magnitude<.5 then dir=hr and Vector3.new(hr.CFrame.LookVector.X,0,hr.CFrame.LookVector.Z) or Vector3.xAxis end
   dir=dir.Magnitude>.01 and dir.Unit or Vector3.xAxis
   local function add(x,z) if #burst<scene.PICK_BEAT_MAX then take(x,z,burst) end end
   local beat=scene.PICK_BEATS[pick.beat or ''] or scene.PICK_BEATS.burst
   beat({cx=c.cx,cz=c.cz,r=pick.burst or 10,dx=dir.X,dz=dir.Z,add=add,cube=cube,layer=c.layer,origin=dig.origin,
    took=function(o) return seen[o]==true end})
   scene.pickBeatSerial=(scene.pickBeatSerial or 0)+1
   p.player:SetAttribute('MA_PickBeat',string.format('%s|%d|%.1f|%.1f|%.1f',pick.beat or 'burst',scene.pickBeatSerial,at.X,at.Y+(c.y1 or 0),at.Z))
  end
 end
 return ids,burst
end
-- The beats (Shops.PICK_BEATS): each fills the burst with `add(x, z)` (cell
-- coordinates in its chunk, studs) from the blow's cell (cx, cz), its size
-- r and the blow's flat direction (dx, dz).
scene.PICK_BEAT_MAX=44
do
 local function disk(b,x0,z0,r) for x=-r,r,3 do for z=-r,r,3 do if x*x+z*z<=r*r then b.add(x0+x,z0+z) end end end end
 local function line(b,ax,az,len,half)
  for d=0,len,3 do for w=-half,half,3 do b.add(b.cx+ax*d-az*w,b.cz+az*d+ax*w) end end
 end
 local function turn(b,deg) local a=math.rad(deg);local cs,sn=math.cos(a),math.sin(a);return b.dx*cs-b.dz*sn,b.dx*sn+b.dz*cs end
 scene.PICK_BEATS={
  burst=function(b) disk(b,b.cx,b.cz,b.r) end,
  splinter=function(b) line(b,b.dx,b.dz,b.r*2.4,3) end,
  shock=function(b)
   local r=b.r
   for x=-r-3,r+3,3 do for z=-r-3,r+3,3 do
    local d=math.sqrt(x*x+z*z)
    if d>=r-4 and d<=r+3 then b.add(b.cx+x,b.cz+z) end
   end end
  end,
  cross=function(b) for k=0,3 do local ax,az=turn(b,k*90);line(b,ax,az,b.r*1.4,1.5) end end,
  spiral=function(b)
   local a=0
   while a<14 do
    local rr=b.r*a/14
    local ax,az=turn(b,math.deg(a))
    b.add(b.cx+ax*rr,b.cz+az*rr)
    a+=.35
   end
  end,
  -- Joined cells of the blow's own ground, within r*1.4, found ring by ring.
  chain=function(b)
   local ground=scene.groundName(b.origin.X+b.cx,b.origin.Z+b.cz)
   local queue={{b.cx,b.cz}};local visited={}
   local head=1
   while head<=#queue and head<200 do
    local q=queue[head];head+=1
    for _,o in ipairs({{6.5,0},{-6.5,0},{0,6.5},{0,-6.5}}) do
     local x,z=q[1]+o[1],q[2]+o[2]
     local key=math.floor(x/3+.5)..':'..math.floor(z/3+.5)
     if not visited[key] and (x-b.cx)^2+(z-b.cz)^2<=(b.r*1.4)^2 and scene.groundName(b.origin.X+x,b.origin.Z+z)==ground then
      visited[key]=true
      local cell=DigCube.cellAt(b.cube,b.layer,x,z)
      b.add(x,z)
      if cell and b.took(cell) then table.insert(queue,{x,z}) end
     end
    end
   end
  end,
  star=function(b) for k=0,5 do local ax,az=turn(b,k*60);line(b,ax,az,b.r,1.5) end end,
  fan=function(b) for _,deg in ipairs({-24,0,24}) do local ax,az=turn(b,deg);line(b,ax,az,b.r*1.6,1.5) end end,
  starfall=function(b)
   local rng=Random.new(math.floor(now*1000)%2147483647)
   disk(b,b.cx,b.cz,4)
   for _=1,4 do
    local a=rng:NextNumber()*math.pi*2;local d=rng:NextNumber(b.r*.45,b.r)
    disk(b,b.cx+math.cos(a)*d,b.cz+math.sin(a)*d,5)
   end
  end,
 }
end
-- Plant the flag at `at` unless it already stands over it.
function scene.digSetFlagNear(p,at)
 local plot=p.digPlot
 if plot then
  local half=(plot.x1-plot.x0)*.5
  if math.abs(at.X-plot.cx)<=half and math.abs(at.Z-plot.cz)<=half then plot.busyAt=now;return end
 end
 scene.digSetFlag(p,at,false)
end
-- Walk over to the thrown shovel to pull it out (CrewView asks when close).
function scene.digShovelPickup(p)
 local hr=characterRoot(p)
 local at=p.shovelOut
 if not hr or not at then return end
 local flat=Vector3.new(at.X-hr.Position.X,0,at.Z-hr.Position.Z).Magnitude
 if flat>DigCube.SHOVEL.pickup or math.abs(at.Y-hr.Position.Y)>40 then return end
 scene.digShovelBack(p)
end
function scene.digShovelBack(p)
 if not p.shovelOut then return end
 p.shovelOut=nil;p.player:SetAttribute('MA_ShovelOut',nil)
end
-- The plot's cells in one chunk (DigCube.plotCells), kept until the chunk starts over.
function scene.digPlotCells(plot,dig)
 local entry=plot.cells[dig.key]
 if entry and entry.generation==dig.generation then return entry.set end
 local set=DigCube.plotCells(dig.cube,{plot.x0-dig.origin.X,plot.z0-dig.origin.Z,plot.x1-dig.origin.X,plot.z1-dig.origin.Z})
 plot.cells[dig.key]={generation=dig.generation,set=set}
 return set
end
function scene.digPlotClear(p,done)
 if not p.digPlot then return end
 p.digPlot=nil;p.player:SetAttribute('MA_DigPlot',nil)
 p.digPlotPay=true;p.publishDirty=true
 if done then
  -- (Quietly: the next dig plants the next flag.)
  p.player:SetAttribute('MA_DigPlotDone',now)
 end
 if not p.digging then scene.digRelease(p) end
end
-- Owner, Nov 27: "when drones are done mining, they should not stop, they
-- should just continue to widen the hole on all layers". A plot with no
-- cell left to pick grows a ring (PLOT_WIDEN studs a side, at most every
-- half second): DigCube.plotCells keeps every layer's cells under open
-- rock, so the whole pit widens, top to bottom, from the middle out. It
-- stops growing at PLOT_WIDE_MAX across; only then (nothing left, nobody
-- busy) is the plot done.
local PLOT_WIDEN,PLOT_WIDE_MAX=6,240
function scene.digPlotWiden(p,plot)
 if now<(plot.widenAt or 0) then return true end
 local half=(plot.x1-plot.x0)*.5
 if half*2+PLOT_WIDEN*2>PLOT_WIDE_MAX then return false end
 plot.widenAt=now+.5
 half+=PLOT_WIDEN
 plot.x0,plot.z0,plot.x1,plot.z1=plot.cx-half,plot.cz-half,plot.cx+half,plot.cz+half
 plot.cells={};plot.busyAt=now
 p.player:SetAttribute('MA_DigPlot',string.format('%d,%d,%d,%d,%d',math.floor(plot.x0),math.floor(plot.z0),math.ceil(plot.x1),math.ceil(plot.z1),p.digPlotSerial or 0))
 for _,d in ipairs(p.drones) do if not d.digJob then d.digPickAt=math.min(d.digPickAt or 0,now+.1) end end
 return true
end
function scene.digPlotIdle(p,plot,building)
 if not building and scene.digPlotWiden(p,plot) then return end
 local busy=building
 for _,o in ipairs(p.drones) do if o.digJob then busy=true;break end end
 if busy then plot.busyAt=now
 elseif now-plot.busyAt>1.5 then scene.digPlotClear(p,true) end
end
-- How much of the plot is dug and what its haul is worth so far (the one
-- pinned line on screen), twice a second.
function scene.digPlotProgress(p)
 local plot=p.digPlot
 if not plot or now<(plot.progressAt or 0) then return end
 plot.progressAt=now+.5
 local total,gone=0,0
 for key,entry in pairs(plot.cells) do
  local ch=scene.digField.chunks[key]
  if ch and ch.cube and ch.generation==entry.generation then
   for id in pairs(entry.set) do total+=1;if ch.cube.removed[id] then gone+=1 end end
  end
 end
 if total>0 then p.player:SetAttribute('MA_DigPlotProgress',math.floor(gone/total*100+.5)) end
 p.player:SetAttribute('MA_DigHaul',math.floor(p.digHaul or 0))
end
-- The catch streak (DigCube.STREAK_*), counted here on the server: the
-- count the next gem caught now would be, and the commit once it is in the
-- bag. digStreakMult is what rock collected right now is worth.
function scene.digStreakNext(p)
 return (now-(p.streakAt or -math.huge)<=DigCube.STREAK_WINDOW) and (p.streak or 0)+1 or 1
end
function scene.digStreakSet(p,n)
 p.streak=n;p.streakAt=now
 p.player:SetAttribute('MA_DigStreak',n)
end
function scene.digStreakMult(p)
 if p.streak and now-(p.streakAt or -math.huge)<=DigCube.STREAK_WINDOW then return DigCube.streakMult(p.streak) end
 if p.streak then p.streak=nil;p.player:SetAttribute('MA_DigStreak',0) end
 return 1
end
function scene.digOpenGeode(id,g,dig)
 dig=dig or g.ch or scene.dig;local cube=dig.cube
 local c=cube.cells[id]
 dig.geodes[id]=nil
 if cube.sealed then cube.sealed[id]=nil end
 if DigCube.remove(cube,id) then dig.recent[id]=now end
 table.insert(dig.ops,DigCube.formatOp({id},nil,g.tier,g.treasure and 'X' or 'G'))
 scene.digMark(dig)
 dig.carved[id]=nil
 table.insert(dig.csg,{generation=dig.generation,ids={id},queuedAt=os.clock()})
 scene.digCarveLoop(dig)
 local at=dig.origin+Vector3.new(c.cx,c.y1+.6,c.cz)
 for i=1,g.count or (g.treasure and DigCube.TREASURE_GEMS or 1) do
  table.insert(dig.pending,{at=now+GEODE_LAUNCH+(i-1)*.15,p=g.p,owner=g.owner,tier=g.tier,volume=g.volume,position=at+Vector3.new(0,i*.3,0),high=true})
 end
 scene.digPublishGeodes(dig)
 scene.digCollapse({id},nil,g.p,g.owner,dig)
end
-- Is this root over the sealed cell (on it, or in a stage hole cut in it)?
function scene.digOverGeode(hr,c,slack,dig)
 local l=hr.Position-(dig or scene.dig).origin
 local above=l.Y-c.y1
 return math.sqrt((l.X-c.cx)^2+(l.Z-c.cz)^2)<=c.radius+1.2+slack and above>=1-(c.y1-c.y0)-slack and above<=5.5+slack
end
-- The owner's client asks to open a sealed cell it just landed on. Checked
-- loosely (latency): its owner, standing over it.
function scene.digRequestOpen(p,payload)
 local dig=scene.dig
 if type(payload)=='table' and payload.chunk~=nil then dig=scene.digField.chunks[tostring(payload.chunk)] end
 if not dig or not dig.ready then return end
 local cube=dig.cube
 local id=type(payload)=='table' and tonumber(payload.id)
 local g=id and dig.geodes[id]
 local hr=characterRoot(p)
 if not g or (g.owner~=0 and g.p~=p) or not hr or cube.removed[id] then return end
 if scene.digOverGeode(hr,cube.cells[id],3,dig) then
  if g.owner==0 then g.owner=p.player.UserId;g.p=p end
  scene.digOpenGeode(id,g,dig)
 end
end
-- Landing on it from a jump (owner, Nov 22: you actually have to jump;
-- walking or standing on it does nothing).
function scene.digLanded(hr,c,dig)
 local velocity=hr.AssemblyLinearVelocity
 return velocity~=nil and velocity.Y<=-GEODE_LANDING and scene.digOverGeode(hr,c,0,dig)
end
-- A geode goes public (owner 0) once its owner left or has not dug for 90 s;
-- then anyone who lands on it (or asks with DigOpen) opens it and is paid.
function scene.digGeodeStep(dig)
 dig=dig or scene.dig;local cube=dig.cube
 local changed=false
 for id,g in pairs(dig.geodes) do
  local c=cube.cells[id]
  if cube.removed[id] then dig.geodes[id]=nil;changed=true
  elseif c then
   if g.owner~=0 then
    local p=profiles[g.owner]
    if p~=g.p or (p and not p.digging and now-(p.digLeftAt or now)>90) then g.owner=0;g.p=nil;changed=true end
   end
   local opener=nil
   if g.owner==0 then
    for _,p in pairs(profiles) do local hr=characterRoot(p);if hr and scene.digLanded(hr,c,dig) then opener=p;break end end
   else
    local hr=characterRoot(g.p)
    if hr and scene.digLanded(hr,c,dig) then opener=g.p end
   end
   if opener then
    if g.owner==0 then g.owner=opener.player.UserId;g.p=opener end
    scene.digOpenGeode(id,g,dig);changed=false
   end
  end
 end
 if changed then scene.digPublishGeodes(dig) end
end
-- Launch one cargo pickup in its arc and land it on the real rock surface.
function scene.digLaunch(p,owner,cargo,material,stone,rareGem,position,color,nodeId,high,gem)
 local F=scene.digField;local profile=data(p)
 local vx,vy,vz=OreDrops.cargoLaunch(pickupSerial+1,false)
 -- A gem out of a sealed cell flies much higher (owner, Nov 22).
 -- (Nov 22 follow-up: "much less tall" than the first x1.9+6; then
 -- "make gem arcs shorter": x1.1+2.)
 -- Nov 23: a drone-opened gem lands well clear of the hole (about 8-11
 -- studs out, past your reach) so the fountain is something you run through.
 if high then local out=DigCube.SEAL_GEMS and .8 or 1.7+(pickupSerial%3)*.2;vx*=out;vz*=out;vy=vy*1.1+2 end
 local guess=position.Y-1
 -- The cube knows its own floor exactly; carving runs a moment behind, so a
 -- raycast would land drops on rock that is about to disappear (floating gems).
 local function floorAt(x,z)
  local top=scene.digSurface(x,z)
  if top then return top end
  return scene.digFloorAt(x,z,DigCube.GROUND+6)
 end
 local arc=OreDrops.rawArc(position.X,position.Y,position.Z,vx,vy,vz,guess)
 local floor=floorAt(arc.landX,arc.landZ)
 if floor then
  arc=OreDrops.rawArc(position.X,position.Y,position.Z,vx,vy,vz,floor)
  floor=floorAt(arc.landX,arc.landZ) or floor
 end
 scene.spawnOrePickup(F.template,{owner=owner,runId=profile.run.id,nodeId=nodeId,
  material=cargo,tierMaterial=material,value=Workshop.saleItem(cargo).cash,
  stone=stone,rareGem=rareGem,units=1,raw=true,oreArc=true,floor=(floor or guess)+.22,reachBonus=0,modifiers=gem and bit32.bor(scene.weatherMark(),gem.roll and gem.roll.mask or 0) or 0,geode=high==true,
  digTier=gem and gem.tier or nil,digVolume=gem and gem.volume or nil,digRoll=gem and gem.roll or nil,returnUntil=(gem and p.digPlot) and now+DigCube.PLOT.gemWait or nil},
  position,Vector3.new(vx,vy,vz),color)
end
-- Plain rock from a chunk, in the stone of its depth (deeper rock sells for
-- more). No physical pickups: the chunk leaves a little pile of glowing rock
-- dust on the pit floor that flies into your bag once you come close.
local DUST_RANGE=14
-- Owner, Nov 23 (night): "make it so that rock debris is picked up when you
-- touch it instead of fading overtime". true: every chunk's rock (plots
-- too) is left as rubble that stays until its owner touches a piece of it
-- (the client reports the touch: 'CollectRubble'); then the pile flies into
-- the bag. A plot's rock still counts toward its haul. false: the Nov 23
-- behaviour (a plot's rock straight into the bag; dust collected within
-- DUST_RANGE).
scene.DIG_TOUCH_RUBBLE=true
local DUST_STAND=3 -- studs: standing right on the pile's middle collects it too (no client report needed)
local DUST_KEEP=DigCube.RUBBLE_LIFE -- seconds touch rubble waits before it crumbles (its pieces shrink away over that: DigCube.rubbleScale)
function scene.digRock(p,owner,ids,count,position,collect,dig)
 -- (Owner, Nov 26: "the backpack filling up ... sometimes doesnt fill up".
 -- This used to need healthy(p), which is false for the seconds an autosave
 -- holds p.busy every 30 s: rock broken then dropped no rubble at all. A
 -- pile is only a world part; it is credited later through CollectRubble.)
 if not p or p.leaving or not p.player.Parent then return end
 dig=dig or scene.dig;local cube=dig.cube
 local first=cube.cells[ids[1]]
 local layer=first.layer
 local tierIndex=DigCube.layerTier(layer)
 local ore=DigCube.ORES[tierIndex]
 local tier=Workshop.CRYSTAL_BY_MATERIAL[ore.material]
 if not tier then return end
 local c=DigCube.layerColor(cube,layer,position.X-dig.origin.X,position.Z-dig.origin.Z)
 -- Deep-coloured ground pays more for its rock (DigCube.groundPriceMul), and
 -- so does a farther ring (DigCube.ringPayMul).
 local value=math.max(1,math.floor(DigCube.rockPrice(layer)*DigCube.groundPriceMul(position.X,position.Z)*DigCube.ringPayMul(position.X,position.Z)+.5))
 local cargo=Workshop.saleCargo(ore.material,value,true,Workshop.PITY_PERCENT,150,0,'Original')
 -- A plot's rock is the drones' haul: straight into the bag, no pile to
 -- walk to and no pickup text (owner, Nov 23: picking up rocks is lame;
 -- far too cluttered). It is paid out when the plot is finished.
 if p.digPlot and not scene.DIG_TOUCH_RUBBLE then
  local accepted=Pro.addCargo(data(p),cargo,count,scene.bagCapacity(p))
  if accepted>0 then
   p.digHaul=(p.digHaul or 0)+Workshop.saleItem(cargo).cash*accepted
   p.dirty=true;p.publishDirty=true
  end
  return
 end
 local part=Instance.new('Part');part.Name='DigDust'
 part.Anchored=true;part.CanCollide=false;part.CanQuery=false;part.CanTouch=false;part.Transparency=1
 part.Size=Vector3.new(.2,.2,.2);part.Position=position
 part:SetAttribute('Owner',owner);part:SetAttribute('Count',count);part:SetAttribute('Units0',count);part:SetAttribute('FloorY',dig.origin.Y+first.y0)
 part:SetAttribute('Color',Color3.fromRGB(c[1],c[2],c[3]));part:SetAttribute('Born',now)
 -- (Dec 6: each pile lies its own time, DigCube.pileLife.)
 local life=scene.DIG_TOUCH_RUBBLE and DigCube.pileLife(math.random()) or 150
 part:SetAttribute('Life',life)
 -- (Meteor rock, scene.meteorAt: vacuuming this pile gives meteor dust too.)
 local met=scene.meteorAt(position)
 if met then
  part:SetAttribute('Meteor',met.kind);part:SetAttribute('MeteorColor',Shops.Meteors.color(met.kind))
  local tag=scene.meteorTag
  if tag and tag.m==met then part:SetAttribute('MeteorId',met.id);part:SetAttribute('MeteorSlot',tag.slot) end
 end
 part.Parent=dig.dustFolder
 local dust={ch=dig,p=p,owner=owner,part=part,position=Vector3.new(position.X,dig.origin.Y+first.y0+.5,position.Z),
  cargo=cargo,material=ore.material,value=value,units=count,initial=count,wx=scene.weatherMark(),readyAt=now+(collect and collect.ready or DigCube.PAUSE*.6),born=now,expires=now+life,range=collect and collect.range or nil,
  meteor=met and met.kind or nil}
 table.insert(scene.digField.dust,dust)
 -- Too many of yours lying (mining fast): the oldest go now, shrinking away.
 do
  local mine,oldest=0,nil
  for _,d in ipairs(scene.digField.dust) do
   if d.p==p and not d.retired and d.expires>now+DigCube.RUBBLE_SHRINK+.5 then
    mine+=1
    if not oldest or d.born<oldest.born then oldest=d end
   end
  end
  if mine>DigCube.RUBBLE_PILES and oldest then
   -- (Dec 8: its pieces go one after another over RUBBLE_SPREAD, each
   -- settling in over RUBBLE_SHRINK; the pile goes after the last.)
   local endAt=now+DigCube.RUBBLE_SHRINK+DigCube.RUBBLE_SPREAD
   oldest.retired=true
   oldest.expires=endAt+.3
   if oldest.part.Parent then oldest.part:SetAttribute('Life',endAt-oldest.born) end
  end
 end
 -- (What vacuumed rock no pile accounts for is worth: your newest pile's
 -- rock, or the one your vacuum last matched; digCollectRubble.)
 p.rubbleLast=dust
end
-- Rock dust flies into its owner's bag when they come within range.
function scene.digDustStep()
 local dig=scene.digField
 if now<dig.dustAt then return end
 dig.dustAt=now+.1
 for i=#dig.dust,1,-1 do
  local dust=dig.dust[i]
  local p=dust.p
  if profiles[dust.owner]~=p or now>=dust.expires or not dust.part.Parent then
   dust.part:Destroy();table.remove(dig.dust,i)
  elseif now>=dust.readyAt and healthy(p) and not scene.DIG_TOUCH_RUBBLE then
   -- (Touch rubble is only picked up by the vacuum, through CollectRubble:
   -- owner, Nov 24, "remove the passive rock sucking".)
   local hr=characterRoot(p)
   local reach=scene.DIG_TOUCH_RUBBLE and DUST_STAND or math.max(dust.range or DUST_RANGE,p.cargoReach or 0)
   if hr and (hr.Position-dust.position).Magnitude<=reach+(scene.DIG_TOUCH_RUBBLE and 3 or 0) then
    if scene.digDustCredit(p,dust) then table.remove(dig.dust,i) end
   end
  end
 end
end
-- Credits a pile of rock dust to its owner's bag; true once it is empty.
function scene.digDustCredit(p,dust,limit)
 -- Rock collected while the gem streak is alive is worth its multiple.
 local mult=scene.digStreakMult(p)
 local cargo=dust.cargo
 local marks=scene.weatherMarks(dust.wx)
 if mult>1 or marks>0 then cargo=Workshop.saleCargo(dust.material,math.min(1000000,math.floor(dust.value*mult+.5)),true,Workshop.PITY_PERCENT,150,marks,'Original') end
 local accepted=Pro.addCargo(data(p),cargo,math.min(dust.units,limit or dust.units),scene.bagCapacity(p))
 if accepted>0 then
  dust.units-=accepted;p.dirty=true;p.publishDirty=true
  scene.orderTick(p,'rock',accepted,{ground=dust.position and scene.groundName(dust.position.X,dust.position.Z) or nil})
  p.collectSerial=(p.collectSerial or 0)+1
  p.collectTotal=(p.collectTotal or 0)+accepted
  p.player:SetAttribute('CollectedOreTotal',p.collectTotal)
  local color=dust.part:GetAttribute('Color') or Color3.new(1,1,1)
  p.player:SetAttribute('MA_Collect',Http:JSONEncode({serial=p.collectSerial,total=p.collectTotal,at=now,units=accepted,pickupId=0,exhausted=dust.units==0,physical=true,mult=mult,wx=marks>0 and marks or nil,
   x=dust.position.X,y=dust.position.Y,z=dust.position.Z,r=math.floor(color.R*255),g=math.floor(color.G*255),b=math.floor(color.B*255)}))
  dust.part:SetAttribute('Count',dust.units)
  -- A plot's rock counts toward the plot's haul, as when it went straight in.
  if p.digPlot then p.digHaul=(p.digHaul or 0)+Workshop.saleItem(cargo).cash*accepted end
  if dust.units==0 then
   dust.part:SetAttribute('CollectedAt',now)
   Debris:AddItem(dust.part,2)
   return true
  end
 elseif now>=(p.rubbleFullAt or 0) then
  p.rubbleFullAt=now+4
  notice(p,'Bag full  ·  sell to pick up more')
 end
 return false
end
-- The vacuum, client driven (owner, Nov 26: "just make it client driven
-- completely ... then just check the TOTAL on the server"; then "it is super
-- janky and somtimes the number does not go up!").
-- The client reports, per pile of yours, the fraction of it that has gone
-- into the vacuum ({part,f}, 0 < f <= 1, only ever rising). Each piece in
-- takes an equal part of what is left of its pile, so the last piece left
-- always finishes it, whatever pieces sank or were redrawn. Whole units
-- are counted per pile, rounded up (rubbleUnitsUpTo, the same rule as
-- DigCubeView's), so a pile's first piece in already moves the
-- bag and a pile never pays more than it held. p.rubbleUnits counts every
-- unit claimed this way, fitted or not (a full bag loses the rest), and is
-- published with the bag (MA_RubbleUnits) so the client lines up with it.
-- Then (owner, Nov 26, later: "you suck up rocks, and the ui reacts, but
-- nothing in the numbers changes. stop being so STRICT with the server
-- checking. just let them get money"). Seen in the owner's Play: 458
-- pieces had gone into the vacuum for 54 units, since a pile held 1-3
-- units however many pieces it broke into, so most pieces moved nothing.
-- Now every piece of yours that goes in is one unit of its pile's rock,
-- and the client's word is taken: it sends {total=,piles=}, total being
-- the pieces its vacuum has taken this session (DigCubeView V.BAG.mine),
-- and whatever of it the server has not paid yet is paid, at the rock of
-- the piles in that report (else your newest pile, p.rubbleLast). The
-- piles' fractions only move the piles (TookFrac, Count: other clients see
-- them shrink, a vacuum drone leaves them). No reach, character or
-- pile-size checks, and the command budget never turns it away
-- (commandPlayer). The only wait is a save in progress (p.busy: the saved
-- copy replaces the profile when it lands); the client keeps sending its
-- total until MA_RubbleUnits reaches it. A full bag takes no more (the
-- vacuum chokes on the client), and what did not fit is still counted.
local function rubbleUnitsUpTo(units,frac) return math.ceil(units*frac-1e-6) end
scene.rubbleUnitsUpTo=rubbleUnitsUpTo
local RUBBLE_REPORT_MAX=150 -- units one report may add (a bad number never floods the bag at once)
local RUBBLE_REACH=80 -- studs: a pile further than this from you is not in your vacuum
scene.RUBBLE_PIECES=16 -- pieces a pile's unit may break into, at most (credit cap per unit emptied)
function scene.digCollectRubble(p,payload)
 if not scene.DIG_TOUCH_RUBBLE or type(payload)~='table' then return end
 if p.leaving or p.busy or not p.player.Parent then return end
 -- (The older form, a bare list of piles, still works.)
 local piles=type(payload.piles)=='table' and payload.piles or payload
 local wanted={}
 for k=1,math.min(#piles,48) do
  local r=piles[k]
  if type(r)=='table' and typeof(r.part)=='Instance' and type(r.f)=='number' and r.f==r.f and r.f>0 then
   wanted[r.part]=math.min(1,r.f)
  end
 end
 local uid=p.player.UserId
 local hr=characterRoot(p)
 local list=scene.digField.dust
 for i=#list,1,-1 do
  local dust=list[i]
  local frac=wanted[dust.part]
  if frac and (dust.p==p or dust.owner==uid) and dust.part.Parent and hr and (dust.part.Position-hr.Position).Magnitude<=RUBBLE_REACH then
   -- (Your vacuum's pile from now on: a vacuum drone lets go of it.)
   dust.playerAt=now;dust.playerTouched=true
   p.rubbleLast=dust
   local f0=dust.frac or 0
   local gone=scene.digDustMark(dust,frac)
   -- Credit in pieces, not the pile's units: every piece in pays one unit
   -- (owner, Nov 26: "just let them get money") and a pile of 1-3 units
   -- breaks into many pieces (458 pieces for 54 units in the owner's Play).
   -- Capping at units brought that back: in the blind playtest 46 of 68
   -- pieces were never paid and the bag snapped back 12 s later. Still
   -- bounded by rock you broke: scene.RUBBLE_PIECES per unit of each pile emptied.
   p.rubbleCredit=(p.rubbleCredit or 0)+math.max(0,(dust.frac or f0)-f0)*(dust.initial or 0)*scene.RUBBLE_PIECES
   -- (Meteor rubble: its share of the pile's dust, scene.meteorDust.)
   if dust.meteor then scene.meteorDust(p,dust,math.max(0,(dust.frac or f0)-f0)*(dust.initial or 0)) end
   if gone then table.remove(list,i) end
  end
 end
 -- A vacuum streak ended (DigCubeView streakBonus): its bonus units are
 -- allowed on top of the pieces, bounded by the run this server has paid
 -- (p.vacRun, the streak's pieces) and one claim a second.
 local bonus=payload.bonus
 if type(bonus)=='table' and now>=(p.vacBonusAt or 0) then
  local n,units=tonumber(bonus.n),tonumber(bonus.units)
  if n and units and n==n and units==units and n>0 and units>0 then
   local allowed=DigCube.vacBonus(math.min(math.floor(n),(p.vacRun or 0)+20))
   local grant=math.min(math.floor(units),allowed)
   if grant>0 then p.rubbleCredit=(p.rubbleCredit or 0)+grant end
   p.vacRun=0;p.vacBonusAt=now+1
  end
 end
 local total=tonumber(payload.total)
 if total and total==total and total<math.huge then
  -- Never more than the piles this player actually emptied (a made-up
  -- total used to fill the bag from nothing); the rest waits for them.
  local owed=math.min(math.floor(total)-(p.rubbleUnits or 0),RUBBLE_REPORT_MAX,math.floor(p.rubbleCredit or 0))
  if owed>0 then
   p.rubbleCredit-=owed
   -- (The streak's run: what its bonus may be counted on.)
   if now-(p.vacRunAt or -math.huge)>DigCube.VAC_KEEP+Shops.gearValue(data(p),'hold')+3 then p.vacRun=0 end
   p.vacRun=(p.vacRun or 0)+owed;p.vacRunAt=now
   p.rubbleUnits=(p.rubbleUnits or 0)+owed;p.publishDirty=true
   local rock=p.rubbleLast
   if rock then scene.digDustAdd(p,rock,owed) end
  end
 end
end
-- Move a pile up to `frac` taken (its Count and TookFrac for every client);
-- true once it is used up.
function scene.digDustMark(dust,frac)
 local total=dust.initial or dust.units
 dust.initial=total
 if frac<=(dust.frac or 0) then return false end
 dust.frac=frac
 dust.units=math.max(0,total-rubbleUnitsUpTo(total,frac))
 dust.part:SetAttribute('TookFrac',frac);dust.part:SetAttribute('Count',dust.units)
 if frac>=1 then
  dust.units=0;dust.part:SetAttribute('Count',0)
  dust.part:SetAttribute('CollectedAt',now)
  Debris:AddItem(dust.part,2)
  return true
 end
 return false
end
-- A vacuum drone's sip (Helpers): one more unit of the pile, into its
-- hopper rather than the bag (it packs the hopper into a cube you pick up).
-- The pile's TookFrac and Count move as for your own vacuum, so every client
-- draws the pieces going into its mini vacuum (DigCubeView hose). Returns
-- units, the cargo key (streak and weather marks as digDustAdd), the colour
-- and the packed key: the same rock at `pack` times the price (a packed cube
-- holds that much more rock in one square of the bag).
function scene.helperTakeDust(p,dust,pack)
 local total=dust.initial or dust.units
 dust.initial=total
 if total<=0 or (dust.units or 0)<=0 then return 0,nil,nil end
 local old=dust.frac or 0
 local frac=math.min(1,(total-dust.units+1)/total)
 local units=rubbleUnitsUpTo(total,frac)-rubbleUnitsUpTo(total,old)
 dust.frac=frac
 dust.units=math.max(0,total-rubbleUnitsUpTo(total,frac))
 dust.part:SetAttribute('TookFrac',frac);dust.part:SetAttribute('Count',dust.units)
 local mult=scene.digStreakMult(p)
 local cargo=dust.cargo
 local marks=scene.weatherMarks(dust.wx)
 if mult>1 or marks>0 then cargo=Workshop.saleCargo(dust.material,math.min(1000000,math.floor(dust.value*mult+.5)),true,Workshop.PITY_PERCENT,150,marks,'Original') end
 local color=dust.part:GetAttribute('Color') or Color3.fromRGB(170,160,150)
 if frac>=1 then
  dust.units=0;dust.part:SetAttribute('Count',0);dust.part:SetAttribute('CollectedAt',now)
  Debris:AddItem(dust.part,2)
  local list=scene.digField.dust
  for i=#list,1,-1 do if list[i]==dust then table.remove(list,i);break end end
 end
 if units>0 and p.digPlot then p.digHaul=(p.digHaul or 0)+Workshop.saleItem(cargo).cash*units end
 -- (A vacuum drone takes meteor dust as well, scene.meteorDust.)
 if units>0 and dust.meteor then scene.meteorDust(p,dust,units) end
 local packed=cargo
 if (pack or 1)>1 then
  packed=Workshop.saleCargo(dust.material,math.clamp(math.floor(dust.value*mult*pack+.5),1,300000),true,Workshop.PITY_PERCENT,150,marks,'Original')
 end
 return units,cargo,color,packed
end
-- `units` of a pile's rock into the bag (its streak and weather marks);
-- how many fitted.
function scene.digDustAdd(p,dust,units)
 local mult=scene.digStreakMult(p)
 local cargo=dust.cargo
 local marks=scene.weatherMarks(dust.wx)
 if mult>1 or marks>0 then cargo=Workshop.saleCargo(dust.material,math.min(1000000,math.floor(dust.value*mult+.5)),true,Workshop.PITY_PERCENT,150,marks,'Original') end
 local accepted=Pro.addCargo(data(p),cargo,units,scene.bagCapacity(p))
 if accepted>0 then
  p.dirty=true;p.publishDirty=true
  scene.orderTick(p,'rock',accepted,{ground=dust.position and scene.groundName(dust.position.X,dust.position.Z) or nil})
  p.collectSerial=(p.collectSerial or 0)+1
  p.collectTotal=(p.collectTotal or 0)+accepted
  p.player:SetAttribute('CollectedOreTotal',p.collectTotal)
  local color=dust.part:GetAttribute('Color') or Color3.new(1,1,1)
  p.player:SetAttribute('MA_Collect',Http:JSONEncode({serial=p.collectSerial,total=p.collectTotal,at=now,units=accepted,pickupId=0,exhausted=false,physical=true,mult=mult,wx=marks>0 and marks or nil,
   x=dust.position.X,y=dust.position.Y,z=dust.position.Z,r=math.floor(color.R*255),g=math.floor(color.G*255),b=math.floor(color.B*255)}))
  if p.digPlot then p.digHaul=(p.digHaul or 0)+Workshop.saleItem(cargo).cash*accepted end
 elseif now>=(p.rubbleFullAt or 0) then
  p.rubbleFullAt=now+4
  notice(p,'Bag full  ·  sell to pick up more')
 end
 return accepted
end
------------------------------------------------------------------ meteors
-- Meteors (owner, Dec 6: "add meteors. they should fall from the sky ...
-- the meteor landed! you can pick it up as an itme, and also the rock
-- around it is modified so it drops meteor dust"; Shops.Meteors has the
-- whole design). The server says when and where (a random player out in
-- the field, Meteors.NEAR from them), breaks the crater, keeps the rock
-- round it as meteor rock (scene.meteorAt: digRock marks its piles and
-- vacuuming them pays meteor dust, scene.meteorDust), hands out the
-- meteorite (scene.meteorTake) and, for the Nebula and the Comet, holds the
-- crater's rock in the air until someone comes close (scene.meteorRelease)
-- and then makes its rubble (scene.meteorFall). Each meteor is a Folder in
-- ReplicatedStorage.Meteors (so it reaches every client wherever they
-- stand) whose attributes MeteorView draws from: Kind, Target, Sky,
-- GlintAt, StrikeAt, LandedAt, Expires, RockUntil, FallAt, Sharers,
-- TakenBy.
scene.meteors={list={},nextAt=nil,serial=0,stepAt=0,rng=Random.new(),made=0}
-- (Studio: the first one comes soon and the first three are one of each,
-- the best first, so a test sees them all.)
scene.METEOR_STUDIO={first={10,16},every={45,70},kinds={3,2,1}}
-- (In Studio the shower comes sooner and more often, to see it.)
scene.SHOWER_STUDIO={first={60,90},every={300,420}}
function scene.meteorFolder()
 local f=scene.meteorsFolder
 if f and f.Parent then return f end
 f=RS:FindFirstChild('Meteors')
 if not f then f=Instance.new('Folder');f.Name='Meteors';f.Parent=RS end
 scene.meteorsFolder=f
 return f
end
-- Players a meteor may be aimed at: out in the field (not on the landing,
-- in the sky station or in the intro).
function scene.meteorCandidates()
 local out={}
 for _,p in pairs(profiles) do
  local hr=not p.leaving and p.session and characterRoot(p)
  if hr and scene.opened(p,'meteors') and not DigCube.inSky(hr.Position.Y) and not DigCube.neverDug(hr.Position.X,hr.Position.Z,-16) then
   table.insert(out,{p=p,at=hr.Position})
  end
 end
 return out
end
-- Open ground it may land on for p: diggable, in an area p has open, off
-- the landing, the plots, the pads and the landmarks, and clear of any
-- other meteor's rock.
function scene.meteorSiteOk(x,z,p)
 local M=Shops.Meteors
 local r=M.CRATER+3
 if DigCube.neverDug(x,z,r) or DigCube.inLandmark(x,z,r) or DigCube.inExtract(x,z,r) or DigCube.hubGreyAt(x,z) then return false end
 if DigCube.farAt(x,z) or DigCube.lockedAt(x,z,p.rings) or scene.digInBlocked(x,z,-r) then return false end
 local i,j=DigCube.chunkAt(x,z)
 if not DigCube.inField(i,j) or scene.digBlocked(i,j) then return false end
 for _,m in ipairs(scene.meteors.list) do
  local dx,dz=x-m.target.X,z-m.target.Z
  if dx*dx+dz*dz<(M.ROCK*2)^2 then return false end
 end
 return true
end
-- A new meteor (kind and player optional); nil when there is nowhere for it.
function scene.meteorSpawn(kind,p)
 local M=Shops.Meteors;local S=scene.meteors;local rng=S.rng
 local c
 if p then
  local hr=characterRoot(p)
  if hr then c={p=p,at=hr.Position} end
 else
  local list=scene.meteorCandidates()
  if #list>0 then c=list[rng:NextInteger(1,#list)] end
 end
 if not c then return nil end
 local x,z
 for _=1,24 do
  local a=rng:NextNumber()*math.pi*2
  local d=rng:NextNumber(M.NEAR[1],M.NEAR[2])
  local tx,tz=c.at.X+math.cos(a)*d,c.at.Z+math.sin(a)*d
  if scene.meteorSiteOk(tx,tz,c.p) then x,z=tx,tz;break end
 end
 if not x then return nil end
 S.made+=1
 if not kind and inStudio then kind=scene.METEOR_STUDIO.kinds[S.made] end
 kind=kind or M.pick(rng:NextNumber())
 S.serial+=1
 local id='M'..S.serial
 local y=scene.digSurface(x,z) or DigCube.GROUND
 -- It comes in low from one side of that player, so it crosses their sky
 -- (owner, Dec 7: "they streak across teh sky ... so that players can
 -- follow them"), along a line nothing solid stands on near the ground.
 local rays=RaycastParams.new();rays.FilterType=Enum.RaycastFilterType.Exclude;rays.IgnoreWater=true
 local chars={}
 for _,pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(chars,pl.Character) end end
 rays.FilterDescendantsInstances=chars
 local base=math.atan2(z-c.at.Z,x-c.at.X)
 local sky
 for _=1,6 do
  local a=base+(rng:NextNumber()<.5 and -1 or 1)*math.pi/2+rng:NextNumber(-.6,.6)
  sky=M.skyDir(math.cos(a),math.sin(a),rng:NextNumber(M.TILT[1],M.TILT[2]))
  if not workspace:Raycast(Vector3.new(x,y+2,z)+sky*10,sky*600,rays) then break end
 end
 local m={id=id,kind=kind,owner=c.p.player.UserId,target=Vector3.new(x,y,z),sky=sky,glintAt=now+M.LEAD,
  strikeAt=now+M.LEAD+M.GLINT+M.FALL,taken={},state='coming'}
 local f=Instance.new('Folder');f.Name=id
 f:SetAttribute('Id',id);f:SetAttribute('Kind',kind);f:SetAttribute('Target',m.target);f:SetAttribute('Sky',sky)
 f:SetAttribute('GlintAt',m.glintAt);f:SetAttribute('StrikeAt',m.strikeAt);f:SetAttribute('Owner',m.owner);f:SetAttribute('TakenBy',',')
 f.Parent=scene.meteorFolder()
 m.folder=f
 table.insert(S.list,m)
 return m
end
-- The landed meteor whose rock `position` is in (nil: none).
function scene.meteorAt(position)
 local R=Shops.Meteors.ROCK;local life=Shops.Meteors.ROCK_LIFE
 for _,m in ipairs(scene.meteors.list) do
  if m.landedAt and now<m.landedAt+life then
   local dx,dz=position.X-m.target.X,position.Z-m.target.Z
   if dx*dx+dz*dz<=R*R then return m end
  end
 end
 return nil
end
-- Where meteors are coming down or still hanging: their chunks are built
-- and kept (scene.digFieldStep).
function scene.meteorPoints(points)
 for _,m in ipairs(scene.meteors.list) do
  if m.state~='down' and not (m.state=='landed' and now>m.landedAt+3) then
   table.insert(points,Vector3.new(m.target.X,DigCube.GROUND,m.target.Z))
  end
 end
end
function scene.meteorStep()
 local S=scene.meteors;local M=Shops.Meteors
 if now<S.stepAt or not scene.digField then return end
 S.stepAt=now+.1
 local first=inStudio and scene.METEOR_STUDIO.first or M.FIRST
 local every=inStudio and scene.METEOR_STUDIO.every or M.EVERY
 -- The shower (Meteors.SHOWER): told WARN seconds ahead, then a meteor
 -- every GAP seconds for LAST seconds; the single ones wait meanwhile.
 local W=M.SHOWER
 local wFirst=inStudio and scene.SHOWER_STUDIO.first or W.first
 local wEvery=inStudio and scene.SHOWER_STUDIO.every or W.every
 if not S.showerAt then
  if #scene.meteorCandidates()>0 then S.showerAt=now+S.rng:NextNumber(wFirst[1],wFirst[2]) end
 elseif not S.showerEnd and now>=S.showerAt-W.warn then
  local list=scene.meteorCandidates()
  if #list==0 then S.showerAt=now+60
  else
   S.showerStart=S.showerAt;S.showerEnd=S.showerAt+W.last;S.showerNext=S.showerStart
   workspace:SetAttribute('MeteorShower',string.format('%.1f|%.1f',S.showerStart,S.showerEnd))
   for _,c in ipairs(list) do notice(c.p,'A meteor shower is coming! Stay out on open ground') end
  end
 end
 local raining=S.showerEnd~=nil and now>=S.showerStart
 if raining then
  if now>=S.showerEnd then
   S.showerEnd=nil;S.showerStart=nil;S.showerNext=nil
   S.showerAt=now+S.rng:NextNumber(wEvery[1],wEvery[2])
   workspace:SetAttribute('MeteorShower',nil)
   for _,c in ipairs(scene.meteorCandidates()) do notice(c.p,'The meteor shower is over. Pick up what fell') end
   -- (The single ones start again a while after.)
   S.nextAt=now+S.rng:NextNumber(every[1],every[2])
  elseif now>=S.showerNext then
   S.showerNext=now+(scene.meteorSpawn(M.pick(S.rng:NextNumber(),W.weights)) and S.rng:NextNumber(W.gap[1],W.gap[2]) or 1.5)
  end
 elseif not S.nextAt then
  if #scene.meteorCandidates()>0 then S.nextAt=now+S.rng:NextNumber(first[1],first[2]) end
 elseif now>=S.nextAt and not S.showerEnd then
  S.nextAt=scene.meteorSpawn() and now+S.rng:NextNumber(every[1],every[2]) or now+8
 end
 for i=#S.list,1,-1 do
  local m=S.list[i]
  if m.state=='coming' and now>=m.strikeAt then scene.meteorImpact(m) end
  if m.state=='held' then
   local woke=nil
   for _,p in pairs(profiles) do
    local hr=characterRoot(p)
    if hr and not p.leaving then
     local d=hr.Position-m.target
     if Vector3.new(d.X,0,d.Z).Magnitude<=M.WAKE and math.abs(d.Y)<40 then woke=p;break end
    end
   end
   if woke or now>=m.landedAt+M.HOLD_MAX then scene.meteorRelease(m,woke) end
  end
  if m.state=='falling' and now>=m.fallAt+M.DROP then scene.meteorFall(m) end
  if m.landedAt then
   -- The meteorite: each player near takes it once.
   if now<m.landedAt+M.LIFE and now>=m.landedAt+.8 then
    for _,p in pairs(profiles) do
     if not m.taken[p.player.UserId] and healthy(p) then
      local hr=characterRoot(p)
      if hr then
       local d=hr.Position-m.target
       if Vector3.new(d.X,0,d.Z).Magnitude<=M.PICKUP and math.abs(d.Y)<16 then scene.meteorTake(m,p) end
      end
     end
    end
   end
   if now>=m.landedAt+math.max(M.LIFE,M.ROCK_LIFE) then
    m.folder:Destroy();table.remove(S.list,i)
   end
  end
 end
end
-- It lands: the crater is broken by its player (else whoever is nearest).
-- A Meteor's rock is blown out as rubble at once (DigCube Meteor, every
-- pile meteor rock); a Nebula's and a Comet's hangs in the air
-- (DigCube MeteorHold: no rubble yet).
function scene.meteorImpact(m)
 local M=Shops.Meteors;local k=M.KINDS[m.kind]
 m.landedAt=now;m.state=k.effect=='crater' and 'landed' or 'held'
 local y=scene.digSurface(m.target.X,m.target.Z)
 if y then m.target=Vector3.new(m.target.X,y,m.target.Z) end
 local f=m.folder
 f:SetAttribute('Target',m.target);f:SetAttribute('LandedAt',now);f:SetAttribute('Expires',now+M.LIFE);f:SetAttribute('RockUntil',now+M.ROCK_LIFE)
 local p=profiles[m.owner]
 if not p or p.leaving or not p.session then
  p=nil
  local best=math.huge
  for _,q in pairs(profiles) do
   local hr=not q.leaving and q.session and characterRoot(q)
   if hr then local d=(hr.Position-m.target).Magnitude;if d<best then p,best=q,d end end
  end
 end
 if not p then return end
 m.owner=p.player.UserId;f:SetAttribute('Owner',m.owner)
 local style=DigCube.STYLES[k.effect=='crater' and 'Meteor' or 'MeteorHold']
 local r=M.CRATER
 local at=m.target
 local cells=scene.itemPlanCells({radius=r,depth=2},{point=at},at,r+1,function(x,z)
  local d=math.sqrt((x-at.X)^2+(z-at.Z)^2)
  if d>r then return nil end
  return d<=r*.55 and 2 or 1,0
 end,0)
 local by,order={},{}
 for _,n in ipairs(cells) do
  if not n.dig.cube.removed[n.id] then
   local list=by[n.dig]
   if not list then list={};by[n.dig]=list;table.insert(order,n.dig) end
   table.insert(list,n.id)
  end
 end
 local digger={owner=m.owner,role=style.role,id='meteor'..m.id}
 local broke=0
 for _,dig in ipairs(order) do
  local ids=by[dig]
  broke+=#ids
  -- (The crater's deepest cell: where its held rubble lies, scene.meteorFall.)
  local deep=ids[1]
  for _,id in ipairs(ids) do if dig.cube.cells[id].layer>dig.cube.cells[deep].layer then deep=id end end
  if not m.ref or dig.cube.cells[deep].layer>m.ref.dig.cube.cells[m.ref.id].layer then m.ref={dig=dig,id=deep} end
  scene.digBreak({ch=dig,ids=ids,left=table.clone(ids),style=style,code=style.code},digger,p)
 end
 f:SetAttribute('Broke',broke)
end
-- Someone came close to a Nebula's or Comet's hanging rock (or it has hung
-- for HOLD_MAX): it comes down, shared by the players near (the one who
-- woke it first), Meteors.SHARERS at most.
function scene.meteorRelease(m,woke)
 local M=Shops.Meteors
 m.state='falling';m.fallAt=now
 local sharers={}
 if woke then table.insert(sharers,woke) end
 for _,p in pairs(profiles) do
  if #sharers>=M.SHARERS then break end
  local hr=p~=woke and not p.leaving and characterRoot(p)
  if hr and (hr.Position-m.target).Magnitude<=M.SHARE_RANGE then table.insert(sharers,p) end
 end
 m.sharers=sharers
 local ids={}
 for _,p in ipairs(sharers) do table.insert(ids,tostring(p.player.UserId)) end
 m.folder:SetAttribute('Sharers',table.concat(ids,','))
 m.folder:SetAttribute('FallAt',now)
end
-- Its rock has come down: Meteors.PILES piles of meteor rubble for each
-- player sharing it, round the crater. Each pile names its meteor and slot
-- (MeteorId, MeteorSlot), so MeteorView hands it the chunks that fell there.
function scene.meteorFall(m)
 local M=Shops.Meteors;local k=M.KINDS[m.kind]
 m.state='down'
 local ref=m.ref
 local sharers=m.sharers or {}
 if not ref or scene.digField.chunks[ref.dig.key]~=ref.dig or not ref.dig.cube or #sharers==0 then return end
 local slots=#sharers*M.PILES
 local per=math.max(2,math.floor(k.units/slots+.5))
 local slot=0
 for _,p in ipairs(sharers) do
  for j=1,M.PILES do
   slot+=1
   if p.player.Parent and not p.leaving then
    local a=slot/slots*math.pi*2+m.kind
    local d=M.CRATER*(.3+.5*(j-1)/math.max(1,M.PILES-1))
    scene.meteorTag={m=m,slot=slot}
    local ok,err=pcall(scene.digRock,p,p.player.UserId,{ref.id},per,m.target+Vector3.new(math.cos(a)*d,0,math.sin(a)*d),nil,ref.dig)
    scene.meteorTag=nil
    if not ok then warn('[Meteors] pile: '..tostring(err)) end
   end
  end
 end
end
-- The meteorite into p's pocket (Shops.ROCKS, kept across prestige).
function scene.meteorTake(m,p)
 local k=Shops.Meteors.KINDS[m.kind]
 local uid=p.player.UserId
 m.taken[uid]=true
 if Shops.addMeteorite(data(p),k.rock,1)<=0 then return end
 scene.orderTick(p,'meteor',1)
 p.dirty=true;p.publishDirty=true
 local list={}
 for id in pairs(m.taken) do table.insert(list,tostring(id)) end
 m.folder:SetAttribute('TakenBy',','..table.concat(list,',')..',')
 p.meteorSerial=(p.meteorSerial or 0)+1
 p.player:SetAttribute('MA_MeteoriteGot',string.format('%d|%d|%s',m.kind,p.meteorSerial,m.id))
end
-- `units` of a meteor pile taken by p (their vacuum, or their vacuum
-- drone): its dust (Meteors perUnit and the Filters, Shops.dustBonus),
-- fractions carried to the next. The client floats it (MA_MeteorDust:
-- kind|amount|serial|x|y|z).
function scene.meteorDust(p,dust,units)
 local M=Shops.Meteors
 local k=M.KINDS[dust.meteor]
 if not k or not (units>0) then return end
 local profile=data(p)
 p.meteorOwed=p.meteorOwed or {}
 local owed=(p.meteorOwed[dust.meteor] or 0)+M.dustFor(dust.meteor,units)*(1+Shops.dustBonus(profile)/100)
 local whole=math.floor(owed)
 p.meteorOwed[dust.meteor]=owed-whole
 if whole<=0 then return end
 local n=Shops.addDust(profile,k.dust,whole)
 if n<=0 then return end
 p.dirty=true;p.publishDirty=true
 p.meteorDustSerial=(p.meteorDustSerial or 0)+1
 local at=dust.position
 p.player:SetAttribute('MA_MeteorDust',string.format('%d|%d|%d|%.1f|%.1f|%.1f',dust.meteor,n,p.meteorDustSerial,at.X,at.Y,at.Z))
end
-- A gem's cargo. Rolled (`roll`, DigCube.rollGem): its ore's price per kg,
-- with its size and trait bits; else (a sealed gem paid at a chunk reset)
-- its value from the volume of the cell that held it.
function scene.digGemCargo(tier,volume,mult,marks,roll)
 local ore=DigCube.ORES[tier]
 local material=ore and Workshop.CRYSTAL_BY_MATERIAL[ore.material]
 if not material then return nil,nil end
 local value=roll and DigCube.gemValue(tier,roll.kg,mult) or DigCube.gemPrice(tier,volume,mult)
 local mask=bit32.bor(marks or 0,roll and roll.mask or 0)
 return Workshop.saleCargo(ore.material,value,false,100,0,mask,'Original'),ore
end
scene.gemRandom=Random.new()
function scene.digGem(p,owner,tier,volume,position,high,fixed)
 if not healthy(p) then return end
 -- The ground's colour leans the gem's ore (red Ruby, orange Amber, blue
 -- Quartz, purple Violet; the deepest ground can hold Diamond). A buried
 -- gem's ore was leaned when it was placed (`fixed`): all its gems match it.
 if not fixed then tier=DigCube.groundGemTier(position.X,position.Z,tier,scene.gemRandom:NextNumber(),scene.gemRandom:NextNumber()) end
 local roll=DigCube.rollGem(tier,function() return scene.gemRandom:NextNumber() end)
 local cargo,ore=scene.digGemCargo(tier,volume,1,0,roll)
 if not cargo then return end
 -- (The ore shelf on your plot keeps your biggest of each ore.)
 local profile=data(p)
 local best=profile.oreBest or {}
 for i=#best+1,#DigCube.ORES do best[i]=0 end
 if roll and roll.kg>(best[tier] or 0) then best[tier]=roll.kg;profile.oreBest=best;p.dirty=true end
 scene.digLaunch(p,owner,cargo,ore.material,false,true,position,Color3.fromRGB(ore.color[1],ore.color[2],ore.color[3]),'dig:gem:'..scene.digNextGem(),high,{tier=tier,volume=volume,roll=roll})
 p.dirty=true;p.publishDirty=true
end
-- Replicate new ops at most thirty times a second, 64 per attribute so only
-- the newest attribute changes. Called after the drones step, so a break
-- reaches clients in the same tick as the drone's next chunk (DigOp).
function scene.digFlushOps()
 local F=scene.digField
 local waiting=false
 for _,dig in pairs(F.chunks) do
  if dig.dirty then
   if now<dig.publishAt then waiting=true
   else
    dig.dirty=false;dig.publishAt=now+1/30
    local first=math.floor(dig.published/OPS_PER_ATTRIBUTE)+1
    local last=math.ceil(#dig.ops/OPS_PER_ATTRIBUTE)
    for i=first,last do
     dig.holder:SetAttribute('Ops'..i,table.concat(dig.ops,';',(i-1)*OPS_PER_ATTRIBUTE+1,math.min(#dig.ops,i*OPS_PER_ATTRIBUTE)))
    end
    dig.published=#dig.ops
    dig.holder:SetAttribute('OpCount',#dig.ops)
   end
  end
 end
 F.dirty=waiting
end
function scene.digMark(dig)
 dig.dirty=true;scene.digField.dirty=true
end
function scene.digNextGem()
 local F=scene.digField
 F.gemSerial+=1
 return F.gemSerial
end
-- Carve latency report: the holder's CarveLag is the p90 seconds from a
-- break to its cut, over the last 10 s (also printed in Studio).
function scene.digCarveReport()
 local F=scene.digField
 local stats=F.stats
 if now<stats.at then return end
 stats.at=now+10
 local lags=stats.lags
 if #lags==0 then return end
 table.sort(lags)
 local p50,p90=lags[math.max(1,math.ceil(#lags*.5))],lags[math.max(1,math.ceil(#lags*.9))]
 F.folder:SetAttribute('CarveLag',p90)
 -- Carve that much ahead (plus replication), so the hole is there at the break.
 F.carveLead=math.clamp(p90+.3,.6,2.5)
 if inStudio then print(string.format('[DigCube] carve jobs=%d calls=%d p50=%.2f p90=%.2f fails=%d',stats.jobs,stats.calls,p50,p90,stats.fails)) end
 stats.lags={};stats.jobs=0;stats.calls=0;stats.fails=0
end
-- The field's step: load and drop chunks, then each built chunk's gems,
-- geodes and chains; a chunk starts over once it is mostly dug out or
-- nothing is left to cut.
function scene.digStep()
 local F=scene.digField
 local t0=os.clock()
 scene.gemStep()
 scene.digFieldStep()
 scene.digDustStep()
 scene.digCarveReport()
 for _,p in pairs(profiles) do scene.digPlotProgress(p) end
 for _,dig in pairs(F.chunks) do
  if dig.ready then
   scene.digGeodeStep(dig)
   scene.digChainStep(dig)
   for i=#dig.pending,1,-1 do
    local gem=dig.pending[i]
    if now>=gem.at then
     table.remove(dig.pending,i)
     if profiles[gem.owner]==gem.p then scene.digGem(gem.p,gem.owner,gem.tier,gem.volume,gem.position,gem.high) end
    end
   end
   if dig.resetAt then
    if now>=dig.resetAt then scene.digReset(dig) end
   elseif dig.rendered and now>=dig.checkAt then
    dig.checkAt=now+3
    local spent=dig.cube.removedCount>=#dig.cube.cells*.82
    if spent or not DigCube.pick(dig.cube,{random=function() return .5 end}) then dig.resetAt=now+4 end
   end
  end
 end
 scene.digHintStep()
 F.perf.stepTime=(F.perf.stepTime or 0)+os.clock()-t0
end
for _,pin in ipairs(FIELD.PINNED) do
 local ch=scene.digNewChunk(pin[1],pin[2])
 scene.digReset(ch)
 if not scene.dig then scene.dig=ch end
end
end
-- Walking onto / off the dig field: MA_Digging (the toolbar and pickaxe),
-- the plot size, and letting the crew go when you leave. Run for every
-- player each tick, not only from droneStep: a pickaxe-only start has no
-- flying drones, so it never entered dig mode and never got the pickaxe.
function scene.digPresence(p)
 if scene.digActive(p) then
  -- (Owner, Nov 25: "remove the camera can see through ground gimmick":
  -- digging no longer switches the camera to Invisicam; it keeps the normal
  -- Zoom occlusion everywhere.)
  if not p.digging then p.digging=true;p.player:SetAttribute('MA_Digging',true);leaveField(p)
   p.player:SetAttribute('MA_DigPlotSize',Config.DigCube.PLOT.only and Shops.gearValue(data(p),'plot') or nil);p.player:SetAttribute('MA_DigGround',Config.DigCube.GROUND)
  end
  return true
 elseif p.digging then p.digging=false;p.digLeftAt=now;p.player:SetAttribute('MA_Digging',false)
  -- Owner, Nov 25: "your drones should stop mining after you leave". The
  -- crew lets go and follows you; a marked plot waits for you to come back.
  scene.digRelease(p)
  scene.digShovelBack(p)
 end
 return false
end
local function droneStep(d: any,dt: number)
 local p=profiles[d.owner];if not p then return end
 if d.specialRecovery and not d.specialPausedAt and (not d.specialRecovery.part.Parent or now>=d.specialRecovery.startedAt+d.specialRecovery.duration+1.15) then d.specialRecovery=nil end
 if d.hp<=0 then
  if d.digJob then scene.digDrop(d) end
  d.nap=nil;d.velocity=Vector3.zero
  d.state=now>=d.readyAt-C.Assembly and 'Reprinting' or 'Destroyed';d.pos=scene.printSpot(p,d);d.goal=d.pos;d.dropIn=nil
  if R.finishReprint(d,now,d.stats.maxHealth) then d.field=nil;d.commandOutAt=nil end
  return
 end
 -- Dropping in after you land (scene.crewCatchUp): held over its spot, down
 -- in DROP.fall seconds, DROP.rest on the ground, then back to following.
 -- (The client draws the fall itself from DropAt / DropTo.)
 if d.dropIn then
  local q=d.dropIn;local Sky=Shops.SkyStation;local DR=Sky.DROP
  if d.digJob then scene.digDrop(d) end
  d.mining=false;d.velocity=Vector3.zero;d.state='Follow'
  -- (on a paraglider, Sky.GLIDE: in along its glide, not straight down)
  if q.glide then d.pos=Sky.glidePath(q.to,now-q.at,q.seed)
  else
   local u=math.clamp((now-q.at)/DR.fall,0,1)
   d.pos=q.to+Vector3.yAxis*(DR.height*(1-u*u))
  end
  d.goal=d.pos;d.intentGoal=d.pos
  if now<q.at+Sky.dropFall(q)+q.rest then return end
  d.dropIn=nil
 end
 -- Freeze the job during a yielding save; no damage or profile mutation occurs.
 -- Shift the warmup clock so storage latency cannot skip weapon startup.
 if p.busy then
  if d.warmAt then d.warmAt=d.warmAt+dt end
  if d.chargeAt then d.chargeAt=d.chargeAt+dt end
  if d.pickupAt then d.pickupAt=d.pickupAt+dt end
  if d.oreSeatUntil then d.oreSeatUntil+=dt end
  if d.launchAt then d.launchAt=d.launchAt+dt end
  if d.unloadAt then d.unloadAt=d.unloadAt+dt end
  if d.repairChargeAt then d.repairChargeAt=d.repairChargeAt+dt end
  if d.breaker and d.breaker.phase~='Dive' then d.breaker.phaseAt+=dt end
  if d.digJob or d.digWarm or d.digHoldUntil then scene.digPause(d,dt) end
  if d.growAt then d.growAt+=dt end
  if d.lingerUntil then d.lingerUntil+=dt end
  -- Storage freezes work, not safe flight. No profile, damage, reservation or
  -- job transition is mutated here; travel retains its committed destination.
  if store:healthy(p.session) and d.goal then
   if d.breaker and d.breaker.phase=='Dive' and d.breaker.diveStart then
    local job=d.breaker;d.goal=job.impact;d.intentGoal=job.impact
    d.pos,d.velocity=Feel.powerDive(job.diveStart,job.impact,now-job.phaseAt,DroneRoles.BREAKER.diveDuration)
    if now-job.phaseAt>=DroneRoles.BREAKER.diveDuration then d.velocity=Vector3.zero end
   elseif not d.oreDock then move(d,d.intentGoal or d.goal,dt) end
  end
  return
 end
 if not store:healthy(p.session) then release(d);return end
 if d.role=='Courier' then
  d.flightMass,d.loadSpeed=Feel.courierLoad(Pro.droneCargoUnits(data(p),d.id))
 else
  d.flightMass=d.role=='Ballcaster' and 1.65 or d.role=='Needler' and 1.3 or 1.4
 end
 if logistics then
  local station=logistics:station(d)
  if station then
   release(d);d.pos=station;d.goal=station;d.velocity=Vector3.zero;d.state='Docked'
   if logistics:atHome(d) then d.hp=math.min(d.stats.maxHealth,d.hp+8*dt) end
   return
  end
 end
 local hr=characterRoot(p)
 if not hr and d.deployedCarrier and d.field and scene.patchById[d.field] then hr={Position=scene.patchById[d.field].center} end
 if not hr then
  if d.field then leaveField(p,nil,nil,true) end
  if d.state=='Follow' then
   local spawnAt=(scene.spawnPosition or home)+Vector3.new(0,4,0)
   move(d,scene.followGoal(d,spawnAt,#p.drones),dt)
  else
   move(d,home+Feel.formation(d.slot,#p.drones)+Vector3.new(0,d.flightHeight or Feel.FollowHeight,0),dt)
  end
  return
 end
 if scene.napStep(d,p,hr,dt) then return end
 -- A geode on its owner's rope: the crew holds ropes too (scene.geodeDrone).
 if scene.geodeDrone(d,p,hr,dt) then return end
 if scene.digPresence(p) then scene.digDrone(d,p,dt);return end
 if scene.chargingStation and not d.carrierId and d.stats.batteryCapacity>0 then
  local committed=scene.committedWork(d)
  if d.chargedPin and (d.chargedPin~=p.miningSquare or committed) then d.chargedPin=nil end
  if committed and not d.recharging then
   d.battery=math.max(0,d.battery-2*dt)
  end
  -- Committed cuts and seated merges finish before the drone leaves to charge.
  local press=d.role=='Compactor'
  local needsCharge
  if press then
   local finishing=d.pressJob and d.pressJob.startedAt or now<(d.pressUntil or 0)
   needsCharge=not finishing and not scene.pressHasPower(d)
  else
   needsCharge=d.battery<=0 and not scene.finishingDiscreteCut(d)
  end
  if needsCharge and not d.recharging then
   local pin,target=d.squareJob,d.target
   if press then scene.resetPress(d,true) end
   release(d);d.recharging=true
   if pin and pin==p.miningSquare and target and target.hardness>=Workshop.DEEP_CUT_HARDNESS then
    d.resumePin=pin;d.resumeResourceId=target.id
   end
  end
  if d.recharging then
   local localCharge=p.miningSquare and (p.fieldCharge or 0)>0
   local pad=localCharge and p.miningSquare.center or scene.chargingStation.Position
   local limit=localCharge and 7 or 3
   local offset=Feel.formation(d.slot,#p.drones);if offset.Magnitude>limit then offset=offset.Unit*limit end
   local goal=pad+offset+Vector3.new(0,2.6,0)
   d.state='ToCharge';d.chargeSite=nil;move(d,goal,dt)
   if (d.pos-goal).Magnitude<1.4 then
    local rate=localCharge and p.fieldCharge or 35
    d.state='Charging';d.chargeSite=localCharge and 'Field' or 'Depot'
    d.battery=math.min(d.stats.batteryCapacity,d.battery+rate*Workshop.chargeSpeed(data(p))*dt)
    if d.battery>=d.stats.batteryCapacity then
     d.recharging=nil
     if not localCharge then d.chargedPin=p.miningSquare end
    end
   end
   return
  end
 end
 if now<math.max(d.thinkUntil or 0,d.alertUntil or 0) and not d.oreDock and not d.oreSeatUntil
  and not (d.pressJob and d.pressJob.startedAt) and not data(p).run.deliveries[d.id] then
  d.thinkPosition=d.thinkPosition or d.pos
  d.state='Thinking';d.mining=false;d.descentOrigin=nil;d.lastMoveFormation=false
  move(d,d.thinkPosition,dt)
  return
 end
 d.thinkPosition=nil
 if d.lingerUntil and not d.breaker then
  if now<d.lingerUntil then
   d.state='Recover';d.mining=false;move(d,d.lingerGoal or d.pos,dt);return
  end
  d.lingerUntil=nil;d.lingerGoal=nil
 end
 local manifest=data(p).run.deliveries and data(p).run.deliveries[d.id]
 if manifest then
  if d.target or d.combatTarget then release(d) end
  if d.launchAt and now<d.launchAt+RoleConfig.Courier.LaunchHold then
   d.state='Launch';d.goal=d.pos;return
  end
  d.state='Deliver';d.deliveryId=manifest.id
  local goal=scene.courierDeliveryGoal(d,p)
  move(d,goal,dt)
  if (d.pos-goal).Magnitude<1 then
   d.unloadAt=d.unloadAt or now;d.state='Unload'
   d.deliveryArrived=now-d.unloadAt>=RoleConfig.Courier.UnloadHold
  else d.unloadAt=nil;d.deliveryArrived=false end
  return
 end
 if d.role=='Courier' then
  d.mining=false;d.field=nil
  if scene.runStart then
   if not scene.collectGroundCargo(d,p,hr,dt) and not scene.holdSquare(d,p,dt) then
    d.state='Follow'
    move(d,scene.followGoal(d,hr.Position,#p.drones,hr.AssemblyLinearVelocity,dt),dt)
   end
   return
  end
  if logistics:capacity(p)<=0 then
   d.deliveryRequested=false;d.pickupAt=nil;d.state='StorageFull'
   if scene.holdSquare(d,p,dt) then return end
   move(d,scene.followGoal(d,hr.Position,#p.drones,hr.AssemblyLinearVelocity,dt),dt);return
  end
  if scene.emptierReady(d,data(p)) and now>=(d.collectAfter or 0) then
   local rank=0;for _,other in ipairs(p.drones) do if other.role=='Courier' then rank+=1;if other==d then break end end end
   d.state='Collect';move(d,hr.Position+scene.emptierOffset(rank),dt)
   if (d.pos-hr.Position).Magnitude<=RoleConfig.Courier.PickupDistance and los(d.pos,hr.Position,hr.Parent,{droneFolder}) then
    d.pickupAt=d.pickupAt or now;d.state='Pickup'
    d.deliveryRequested=now-d.pickupAt>=RoleConfig.Courier.PickupHold
   else d.pickupAt=nil;d.deliveryRequested=false end
  else
   d.pickupAt=nil;d.deliveryRequested=false
   if not scene.holdSquare(d,p,dt) then followRole(d,p,hr,dt) end
  end
  return
 elseif d.role=='Vacuum' then
  if p.vacuum==d and p.vacuumTarget then
   d.state='Vacuum';move(d,p.vacuumTarget.position,dt)
  else followRole(d,p,hr,dt) end
  return
 elseif d.role=='Compactor' then
  if now<(d.pressUntil or 0) then d.state='Press';d.goal=d.pos;d.velocity=Vector3.zero
  elseif d.pressJob and d.pressJob.castAt then
   d.state=d.pressJob.startedAt and 'Press' or 'Intake';d.goal=d.pressJob.position;d.intentGoal=d.goal;d.velocity=Vector3.zero
  elseif d.pressJob then
   d.state='Intake';move(d,d.pressJob.position,dt)
  elseif not scene.holdSquare(d,p,dt) then followRole(d,p,hr,dt) end
  return
 elseif d.role=='Medic' then supportDrone(d,p,hr,dt);return
 elseif d.role=='Dart' then growerDrone(d,p,hr,dt);return
 elseif DroneRoles.ability(d.role) then roleAbilityStep(d,p,hr,dt);return end
 scene.squareStep(p,d)
 if not d.target and not d.breaker and scene.holdSquare(d,p,dt) then return end
 if d.role=='Charger' and not d.field then
  local selected=workingField(p,hr)
  if selected then d.field=selected.id end
 end
 local field=d.field and scene.patchById[d.field]
 -- Cleared/safe mining orders are independent jobs. Combat still has the
 -- owner leash and server-owned guard participation.
 local idleManual=field and not d.autoField and not d.target
 if field and not d.deployedCarrier and (not playerCanMine(p,field) or idleManual) and (hr.Position-field.center).Magnitude>(C.CommandRadius or 90) then
  d.commandOutAt=d.commandOutAt or now
  if now-d.commandOutAt>3 then leaveDroneField(p,d);field=nil end
 else d.commandOutAt=nil end
 if field then
  if field.e.phase=='Active' and R.participates(field.e,d,data(p).run.id) then
   attackDrone(d,field,dt)
  elseif playerCanMine(p,field) then
   if d.deployedCarrier and logistics:capacity(p)<=0 then
    release(d);d.state='StorageFull';scene.waitAtPlot(d,p,field,nil,dt)
   elseif not d.deployedCarrier and not d.squareJob and not nearMiningField(hr.Position,field) then
    -- Ore goes into a backpack carried by the owner. Leaving the plot brings
    -- the swarm along. The profile-level leash clears the order before work resumes.
    if field.junk then leaveDroneField(p,d) end
    d.mining=false;d.warmAt=nil;d.mineCharge=0;d.state='Follow'
    move(d,scene.followGoal(d,hr.Position,#p.drones,hr.AssemblyLinearVelocity,dt),dt)
   elseif DroneCatalog.Types[d.role] and not DroneRoles.isMiner(d.role) then specialDrone(d,p,field,dt)
   elseif d.role=='Charger' then breakerDrone(d,p,hr,field,dt)
   else mineDrone(d,p,field,dt) end
  else leaveDroneField(p,d) end
 else
  d.mining=false;d.combatTarget=nil
  d.chargeAt=nil;d.chargeTarget=nil
  local height=d.flightHeight or Feel.FollowHeight
  -- (Return flies to `home`, up on the station: from the ground it only follows.)
  if d.state~='Return' or (Config.DigCube.HUB_GROUND_R<=0 and not Config.DigCube.inSky(hr.Position.Y)) then d.state='Follow' end
  local goal=d.state=='Return' and home+Feel.formation(d.slot,#p.drones)+Vector3.new(0,height,0) or scene.followGoal(d,hr.Position,#p.drones,hr.AssemblyLinearVelocity,dt)
  move(d,goal,dt)
  if d.state=='Return' and (d.pos-goal).Magnitude<1 then d.state='Follow' end
  if (d.pos-home).Magnitude<22 then d.hp=math.min(d.stats.maxHealth,d.hp+8*dt) end
 end
end
function scene.publishCharger()
 local indicator=scene.chargeIndicator
 if not indicator then return end
 local focus=scene.chargerFocus
 if focus and (drones[focus.id]~=focus or focus.state~='Charging' or focus.chargeSite~='Depot' or focus.hp<=0) then
  if drones[focus.id]==focus and focus.hp>0 and focus.battery>=focus.stats.batteryCapacity then
   scene.chargerFullUntil=now+.28
  end
  focus=nil
 end
 local full=now<(scene.chargerFullUntil or 0)
 if not focus and not full then
  for id,d in pairs(drones) do
   if d.state=='Charging' and d.chargeSite=='Depot' and d.hp>0 and (not focus or id<focus.id) then focus=d end
  end
 end
 scene.chargerFocus=focus
 local progress=if full then 1 elseif focus then math.clamp(focus.battery/focus.stats.batteryCapacity,0,1) else nil
 if indicator:GetAttribute('ChargeProgress')~=progress then indicator:SetAttribute('ChargeProgress',progress) end
end
function scene.insideSquareField(position)
 for _,bed in ipairs(scene.squareFields) do
  if Mining.inField(position,bed) then return true end
 end
 return false
end
local function snapshotDrone(d)
 local pose=CFrame.new(d.pos)*CFrame.Angles(0,d.yaw,0)
 if d.publishedPose~=pose then d.model:PivotTo(pose);d.publishedPose=pose end
 local profile=data(profiles[d.owner])
 local delivery=profile.run.deliveries[d.id]
 local slots=scene.runStart and d.role=='Courier' and Workshop.emptierBatch(profile) or 0
 local counter=scene.runStart and scene.packStation or scene.converter or scene.packStation
 local salePosition=counter.Position
 if slots>0 then
  -- Alternate the two Emptiers across the field-facing side of the nameplate.
  local lane=(d.slot%2==0 and -1 or 1)*counter.Size.X*.22
  salePosition=counter.CFrame:PointToWorldSpace(Vector3.new(lane,counter.Size.Y*.5,counter.Size.Z*.22))
 end
 local deliveryId=delivery and delivery.id or ''
 local load=delivery and delivery.cargo or profile.run.droneCargo[d.id]
 local units=slots>0 and math.min(slots,Pro.droneCargoUnits(profile,d.id)) or Pro.deliveryUnits(profile,d.id)
 if slots>0 and (d.displayedDelivery~=deliveryId or d.displayedUnits~=units) then
  d.displayedDelivery=deliveryId;d.displayedUnits=units
  local materials,shown={},{}
  if load then
   for material in pairs(load) do table.insert(materials,material) end
   table.sort(materials)
   local remaining=table.clone(load)
   -- Preserve each occupied grip when a differently colored rock arrives.
   for _,material in ipairs(d.displayedMaterials or {}) do
    if (remaining[material] or 0)>0 and #shown<6 then
     table.insert(shown,material);remaining[material]-=1
    end
   end
   for _,material in ipairs(materials) do
    for _=1,math.min(remaining[material],6-#shown) do table.insert(shown,material) end
   end
  end
  d.displayedMaterials=shown
  d.deliveryMaterials=table.concat(shown,';')
 end
 local groundCargo=d.orePickupId and pickups[d.orePickupId]
 local target=d.target
 if target and (target.paid or target.hp<=0 or not target.part.Parent) then retireTarget(d);target=nil end
 local breakContact=d.mineBreakContact
 if breakContact and (now>=breakContact.untilTime or not healthy(profiles[d.owner]) or d.hp<=0) then d.mineBreakContact=nil;breakContact=nil end
 if (d.forkUntil or 0)<=now then d.forkTargetId=nil end
 if (d.chainUntil or 0)<=now then d.chainTargetId=nil end
 local combatTarget=d.state=='Attack' and d.mining and d.combatTarget
 local combatId=combatTarget and combatTarget.hp>0 and combatTarget.model.Parent and combatTarget.model:GetAttribute('TurretId') or ''
 local mining=not profiles[d.owner].busy and d.state=='Mine' and d.mining and target~=nil
 local values={Owner=d.owner,DroneId=d.id,DroneName=d.name,Name=d.name,Type=d.owned.type,Role=d.role,FlightHeight=d.flightHeight or Feel.FollowHeight,Life=d.life,State=d.state,HP=d.hp,MaxHP=d.stats.maxHealth,ChargeAt=d.chargeAt or 0,Firing=combatId~='',
  Battery=math.round((d.battery or 0)*10)/10,MaxBattery=d.stats.batteryCapacity,
  ThinkUntil=d.thinkUntil or 0,AlertFrom=d.alertFrom or 0,AlertUntil=d.alertUntil or 0,PressStarted=d.pressJob and d.pressJob.startedAt or 0,
  PressFinish=d.pressJob and d.pressJob.finishAt or 0,
  BatteryPowered=scene.chargingStation~=nil and d.stats.batteryCapacity>0,
  HideBattery=scene.insideSquareField(d.pos) or profiles[d.owner].digging==true,
  DigCell=d.digCell or 0,DigChunk=d.digJob and (d.digJob.ch or scene.dig).key or '',DigOp=d.digJob and ('c'..d.digJob.key..'~'..d.digJob.code) or '',DigChunkSize=d.digJob and d.digJob.size or '',DigPoint=d.digPoint or d.pos,DigProgress=d.digProgress or 0,
  GeodeRope=d.geodeRope or '',GeodeWait=d.geodeWait or '',
  DigMining=d.digJob~=nil and d.digJob.kernel=='beam' and d.mining==true and not profiles[d.owner].busy,
  InMiningPlot=profiles[d.owner].miningSquare~=nil and Mining.selectorContains(profiles[d.owner].miningSquare.center,profiles[d.owner].miningSquare.half,d.pos),
  BatteryWorking=(d.role=='Compactor' and d.state=='Press') or scene.committedWork(d) or combatId~='',
  PressWaiting=d.pressWaiting==true,
  Position=d.pos,Goal=d.goal,Velocity=d.velocity or Vector3.zero,FlightSteering=d.flightSteering or Vector3.zero,
  FlightMass=d.flightMass or 1,FlightResponse=d.flightResponse or 1,FlightWork=d.flightWork==true,
  Yaw=d.yaw,WorkPaused=profiles[d.owner].busy,MotionPaused=not store:healthy(profiles[d.owner].session) and d.hp>0,MaxStep60=d.flightSpeed or travelSpeed(d),PhaseSeed=d.owned.base.maxStep60*200,FormationSlot=d.slot,FleetCount=#profiles[d.owner].drones,
  TargetId=target and target.id or '',CombatTargetId=combatId,TargetPosition=target and target.position or (combatId~='' and combatTarget.emitter.Position) or d.pos,Mining=mining,BeamSince=d.beamSince,WarmupStart=d.warmAt or 0,WarmupDuration=d.digWarmFor or scene.miningWarmup(d,target),
  DoubleBeam=d.stats.doubleBeam==1,TwinThrusters=d.stats.twinThrusters==1,OreDuplicator=d.stats.oreDuplicator==1,
  BeamVariant=d.owned.beamVariant,MiningStyle=d.digging and (Config.DigCube.style(d.role).beam or 'None') or (DroneRoles.isMiner(d.role) and 'Cutter' or 'None'),MinePulseSerial=d.minePulseSerial,MinePulseAt=d.minePulseAt,MinePulseTargetId=d.minePulseTargetId,
  RecallSerial=d.recallSerial or 0,RecallAt=d.recallAt or 0,
  BreakerDiveStart=d.breaker and d.breaker.diveStart or d.pos,BreakerImpact=d.breaker and d.breaker.impact or d.pos,BreakerPhaseAt=d.breaker and d.breaker.phaseAt or 0,BreakerDiveDuration=d.breaker and d.breaker.diveDuration or DroneRoles.BREAKER.diveDuration,
  BreakerLiftFrom=d.breaker and d.breaker.liftFrom or false,BreakerLiftTo=d.breaker and d.breaker.liftTo or false,BreakerLiftFor=d.breaker and d.breaker.liftFor or 0,
  BreakerContactSerial=d.contactSerial or 0,BreakerContactAt=d.contactAt or 0,ImpactAt=d.impactAt or 0,
  DeliveryUnits=units,DeliveryId=deliveryId,DeliverySlots=slots,DeliveryMaterials=d.deliveryMaterials or '',AutoFieldId=d.autoField or 0,
  CourierDock=d.oreDock or false,CourierDockYaw=d.oreYaw or false,
  CourierPickupPoint=d.oreDock and d.oreHookPoint or false,CourierGrappling=d.oreDock~=nil,
  CourierHookOre=d.oreDock and d.orePickupId or d.oreLoadedId or 0,
  CourierEntryOffset=d.oreDock and d.oreEntryOffset or Vector3.zero,
  CourierEntryVelocity=d.oreDock and d.oreEntryVelocity or false,
  CourierApproachTime=d.oreDock and d.oreApproachTime or false,CourierReturnTurn=d.oreDock and d.oreReturnTurn or false,
  CourierPacked=groundCargo and groundCargo.compacted==true or false,
  CourierLoadedOre=d.oreLoadedId or 0,CourierLoadedMaterial=d.oreLoadedMaterial or '',CourierLoadedAt=d.oreLoadedVisualAt or 0,
  CourierPickupAt=d.pickupAt or 0,CourierPickupHold=RoleConfig.Courier.PickupHold,CourierLaunchAt=d.launchAt or 0,CourierLaunchHold=RoleConfig.Courier.LaunchHold,
  CourierUnloadAt=d.unloadAt or 0,CourierUnloadHold=RoleConfig.Courier.UnloadHold,CourierSaleSerial=d.saleSerial or 0,CourierSaleAt=d.saleAt or 0,SellPosition=salePosition,
  Healing=d.hp>0 and d.healTargetId~=nil and now<(d.healUntil or 0),HealTargetId=d.healTargetId or '',
  RepairChargeAt=d.repairChargeAt or 0,RepairChargeDuration=RoleConfig.Types.Medic.ChargeWindup,
  CanMine=DroneRoles.isWorker(d.role),AutomationMineEnabled=DroneRoles.isWorker(d.role) and (d.stats.plotAuto or 0)>0,AutomationHaulEnabled=d.role=='Courier',WorkRole=DroneRoles.job(d.role),ImpactSerial=d.impactSerial or 0,
  MineBreakSerial=d.mineBreakSerial,MineBreakAt=breakContact and breakContact.at or 0,MineBreakUntil=breakContact and breakContact.untilTime or 0,
  MineBreakPrimaryId=breakContact and breakContact.primaryId or '',MineBreakSecondaryId=breakContact and breakContact.secondaryId or '',MineBreakBeamSince=breakContact and breakContact.beamSince or 0,
  ReprintAt=(d.hp<=0 and d.readyAt<math.huge) and d.readyAt or 0,DropAt=d.dropIn and d.dropIn.at or 0,DropTo=d.dropIn and d.dropIn.to or Vector3.zero,DropWake=d.dropIn and d.dropIn.at+Shops.SkyStation.dropFall(d.dropIn)+d.dropIn.rest or 0,DropGlide=d.dropIn~=nil and d.dropIn.glide==true,DropSeed=d.dropIn and d.dropIn.seed or 0,SnapshotAt=now,ShotSerial=d.shotSerial,ShotAt=d.lastShotAt,LastCritAt=d.lastCritAt,Shield=d.shield,
  ForkTargetPosition=d.forkTarget or d.pos,ForkTargetId=(d.forkUntil or 0)>now and (d.forkTargetId or '') or '',ForkUntil=d.forkUntil or 0,
  ChainTargetPosition=d.chainTarget or d.pos,ChainTargetId=(d.chainUntil or 0)>now and (d.chainTargetId or '') or '',ChainUntil=d.chainUntil or 0,
  GeodeMultiplier=d.stats.geodeMultiplier,FinisherMultiplier=d.stats.finisherMultiplier,SalvageFraction=d.stats.salvageFraction,ChainRange=d.stats.splashRange}
 local published=d.publishedAttributes or {};d.publishedAttributes=published
 for k,v in pairs(values) do if published[k]~=v then d.model:SetAttribute(k,v);published[k]=v end end
 if published.CarrierId~=d.carrierId then d.model:SetAttribute('CarrierId',d.carrierId);published.CarrierId=d.carrierId end
 local deployed=d.deployedCarrier==true
 if published.DeployedCarrier~=deployed then d.model:SetAttribute('DeployedCarrier',deployed);published.DeployedCarrier=deployed end
end
-- Publish pause transitions immediately, not only on the periodic snapshot.
-- Resume position and goal are sent before the pause flag is cleared.
local function setMotionPaused(p: any,paused: boolean)
 for _,d in ipairs(p.drones) do
  if d.model and d.model.Parent and d.hp>0 then
   d.publishedAttributes=nil -- Immediate pause writes invalidate snapshot deltas.
   local effectJob=d.specialJob or d.specialRecovery
   local effectPart=d.specialJob and d.target and d.target.part or d.specialRecovery and d.specialRecovery.part
   if effectPart and not effectPart.Parent then effectJob=nil;effectPart=nil end
   local ownsEffect=effectPart and effectPart:GetAttribute('EffectDrone')==d.id
   if paused then
    if effectJob and effectPart and not d.specialPausedAt then
     d.specialPausedAt=now
     if ownsEffect then effectPart:SetAttribute('EffectPausedAt',now) end
     if effectJob.projectile and effectJob.projectile.Parent then effectJob.projectile:SetAttribute('PausedAt',now) end
    end
    d.model:SetAttribute('Mining',false);d.model:SetAttribute('Firing',false)
    d.mineBreakContact=nil;d.model:SetAttribute('MineBreakUntil',0);d.model:SetAttribute('MineBreakPrimaryId','');d.model:SetAttribute('MineBreakSecondaryId','')
   elseif d.specialPausedAt then
    if effectJob and effectPart then
     local pausedFor=math.max(0,now-d.specialPausedAt)
     effectJob.startedAt+=pausedFor
     if effectJob.projectile and effectJob.projectile.Parent then
      effectJob.projectile:SetAttribute('StartedAt',effectJob.startedAt);effectJob.projectile:SetAttribute('PausedAt',0)
     end
     if ownsEffect then
      if effectJob.impacted then effectPart:SetAttribute('EffectDoneAt',(effectPart:GetAttribute('EffectDoneAt') or now)+pausedFor) end
      effectPart:SetAttribute('EffectStartedAt',effectJob.startedAt);effectPart:SetAttribute('EffectPausedAt',0)
     end
     if d.specialRecovery then
      local retired=resources[effectPart:GetAttribute('ResourceId')]
      if retired and retired.removeAt then retired.removeAt+=pausedFor end
     end
    end
    d.specialPausedAt=nil
   end
   d.model:SetAttribute('Position',d.pos);d.model:SetAttribute('Goal',d.goal);d.model:SetAttribute('Yaw',d.yaw)
   d.model:SetAttribute('WorkPaused',paused)
   d.model:SetAttribute('MotionPaused',not store:healthy(p.session))
  end
 end
end
local function resolveAfter(p,result)
 local after=p.pendingAfter;p.pendingAfter=nil
 local outcome=p.pendingOutcome;p.pendingOutcome=nil
 local committed=result and result.committed~=false
 if committed and after and not p.leaving then after(result) end
 if outcome and not p.leaving then outcome(committed and 'accepted' or 'rejected',committed and 'Card installed' or 'Save confirmed no change; try again') end
end
local function transact(p: any,id: any,mutate: any,after: any,outcome: any)
 if p.leaving or p.busy or not store:healthy(p.session) then return false end
 p.busy=true;setMotionPaused(p,true);p.pendingAfter=after;p.pendingOutcome=outcome;publish(p)
 task.spawn(function()
  local ok,result=store:transaction(p.session,id,mutate)
  if ok then p.dirty=false;resolveAfter(p,result)
  else
   notice(p,tostring(result))
   if p.session.readOnly then
    if p.pendingOutcome then p.pendingOutcome('uncertain','Saving outcome is being checked') end
    local recovered,reconciled=store:reconcile(p.session)
    if recovered then resolveAfter(p,reconciled) end
   else
    p.pendingAfter=nil;local report=p.pendingOutcome;p.pendingOutcome=nil
    if report then report('rejected',tostring(result)) end
   end
  end
  p.busy=false;setMotionPaused(p,not store:healthy(p.session));settleRuntime(p);if not p.leaving then publish(p) end
 end)
 return true
end
local logisticsTerrain=MapLayout.plan(C.Fields,{home.X,home.Y,home.Z})
logistics=Logistics.new({C=C,R=R,W=World,root=root,origin=home,profiles=profiles,drones=drones,patches=patches,
 data=data,Pro=Pro,Profile=Pro,Shops=Shops,capacityOf=function(profile) return Ca.capacity(profile,previewPerks(profiles[profile.userId])) end,healthy=healthy,characterRoot=characterRoot,inHome=atHome,
 notice=notice,updateProfile=publish,getClock=function() return now end,transact=transact,
 atDepotStation=function(p) return atStation(p,scene.converter or scene.packStation,18) end,
 groundHeight=function(x,z)
  if root:GetAttribute('DronerevolutionMapVersion') then return root:GetAttribute('LogisticsSurfaceHeight') or 4 end
  return logisticsTerrain:surface(x,z)
 end,
 guid=function() return Http:GenerateGUID(false) end,prices=prices,release=release,
 -- Your orbital storage stands in your plot (Map.PlotRing StorageSpot).
 plotSpot=function(p) local at=p.plot and p.plot:GetAttribute('StorageSpot');return typeof(at)=='Vector3' and at or nil end,
 recall=function(d) local p=profiles[d.owner];if p then leaveDroneField(p,d) end end,
 assignFleet=function(p,field,fleet)
  if not healthy(p) or not playerCanMine(p,field) or activeAssault(p) or #fleet==0 then return false end
  for _,d in ipairs(fleet) do if d.owner~=p.player.UserId or d.hp<=0 or not DroneRoles.isWorker(d.role) then return false end end
  for _,d in ipairs(fleet) do
   if d.field~=field.id then release(d);spend(d) end
   d.field=field.id;d.autoField=field.id;d.state='Travel';d.commandOutAt=nil
  end
  return true
 end,
 canMine=playerCanMine,canDeploy=playerCanMine,isWorker=function(d) return DroneRoles.isWorker(d.role) end})
local function assignOre(p: any,d: any,r: any): boolean
 if d.carrierId or not DroneRoles.isWorker(d.role) or d.target==r or not sameRockType(d,r) then return false end
 local occupied={};for id,slot in pairs(r.slots) do
  if not drones[id] or drones[id].owner~=p.player.UserId then return false end
  occupied[slot]=true
 end
 local slot=1;while slot<=r.limit and occupied[slot] do slot+=1 end
 if slot>r.limit then return false end
 local old=d.field;local resume=d.autoField~=nil or (d.stats.plotAuto or 0)>0;release(d);spend(d)
 d.autoField=resume and r.field.id or nil;d.manualTarget=r.id
 d.field=r.field.id;d.target=r;d.targetSlot=slot;d.state='Travel';d.commandOutAt=nil;p.workField=r.field.id
 r.slots[d.id]=slot;updateSlots(r)
 if old~=d.field then dropFieldIfEmpty(p,old) end
 return true
end
local function dispatchOreQueue(p: any)
 if not healthy(p) or not characterRoot(p) or activeAssault(p) then return {} end
 local assigned={};local queue=p.oreQueue or {};local index=1
 while index<=#queue do
  local r=resources[queue[index]]
  if not r or r.openReady or r.openingAt or r.paid or r.hp<=0 or not r.part.Parent or not playerCanMine(p,r.field) then table.remove(queue,index);p.publishDirty=true
  elseif now<r.readyAt or not nearMiningField(characterRoot(p).Position,r.field) then index+=1
  else
   local best,distance=nil,math.huge
   for _,d in ipairs(p.drones) do
    -- An explicit order may redirect automatic cutting/travel. Never cancel
    -- another manual order, a committed slam, or a specialist's physical job.
    local available=not d.target or (d.autoField and not d.manualTarget)
    if not d.carrierId and d.hp>0 and DroneRoles.isWorker(d.role) and available and d.target~=r and sameRockType(d,r) and not d.breaker and not d.specialJob and not d.specialRecovery
     and (not r.blockedUntil or now>=(r.blockedUntil[d.id] or 0)) then
     local n=(d.pos-r.position).Magnitude+(d.target and 10000 or 0)
     if n<distance then best,distance=d,n end
    end
   end
   if not best then index+=1
   elseif assignOre(p,best,r) then assigned[r.id]=best;table.remove(queue,index);p.publishDirty=true else index+=1 end
  end
 end
 p.oreQueue=queue
 return assigned
end
function scene.dispatchJunk(field)
 local crews={}
 for uid,p in pairs(profiles) do
  local hr=healthy(p) and characterRoot(p)
  if not hr then continue end
  local active,workers=0,{}
  for _,d in ipairs(p.drones) do
   if d.hp>0 and d.field==field.id and d.autoField==field.id and (d.deployedCarrier or (not d.carrierId and nearMiningField(hr.Position,field))) then
    local room=not d.deployedCarrier or logistics:capacity(p)>0
    if d.target and (not room or d.target.paid or not d.target.part.Parent) then release(d) end
    if d.target then active+=1
    elseif room and DroneRoles.isWorker(d.role) and not d.breaker and not d.lingerUntil and not d.specialRecovery then
     table.insert(workers,d)
    end
   end
  end
  if #workers>0 and active<JunkField.CrewCap then table.insert(crews,{id=uid,p=p,active=active,workers=workers,turn=p.junkTurn or 0}) end
 end
 JunkField.dispatch(crews,function(crew)
  for i,d in ipairs(crew.workers) do
   if chooseResource(d,field) then
    table.remove(crew.workers,i)
    scene.junkTurn=(scene.junkTurn or 0)+1;crew.p.junkTurn=scene.junkTurn;crew.turn=scene.junkTurn
    d.state='Travel'
    return true
   end
  end
  return false
 end)
end
function scene.saleMilestoneNotice(p,saleQuartz)
 if not scene.runStart or saleQuartz<=0 then return nil end
 local profile=data(p)
 local run=profile.run
 if run.pendingOffer then return nil end
 local balance=run.wallet.Quartz
 local price=Workshop.price(profile)
 local fundsPack=balance>=price and balance-saleQuartz<price
 local goal=Pro.milestone(profile).earnings
 local earnsPrestige=run.quartzEarnings>=goal and run.quartzEarnings-saleQuartz<goal
 if scene.prestigeOpen and earnsPrestige and (run.packIndex>0 or not fundsPack) then -- (the station is closed: nothing to be ready for)
  return 'Prestige ready'
 end
 -- Cards are tabled (Nov 25): the sale names gear it just made affordable.
 for _,e in ipairs(Shops.GEAR) do
  local level=Shops.gearLevel(profile,e.id)
  -- (Named by the cheapest open shop that sells it; a thing already beaten
  -- by what you hold is not news.)
  local st=Shops.gearShown(e,profile) and Shops.storeOf(e)
  -- (Not while the intro keeps the stores shut: TutorialView greys them, and
  -- "Vacuum Cell ready at the Basic Shop" sent you to a locked door, Dec 7.)
  local open=st and Shops.storeOpen(st.id,p.droneCount or 0) and scene.introOpen(p,'gear')
  local cost=open and level<Shops.gearMax(e,st.id) and not (e.once and e.give<=Shops.current(profile,e)) and Shops.gearPrice(e,level)
  if cost and balance>=cost and balance-saleQuartz<cost then return e.title..' ready at the '..st.title end
 end
end
function scene.sendSaleReceipt(p,id,result,full,target,auto)
 local receipt={id=id,runId=result.runId,revision=data(p).revision,at=now,
  cargo=result.cargo,resources=result.resources,cash=result.quartz,full=full,auto=auto==true,units=result.units,
  milestone=full and scene.saleMilestoneNotice(p,result.quartz) or nil}
 if target then receipt.counter={target.X,target.Y,target.Z} end
 -- The profile also carries recent receipts so a balance snapshot arriving
 -- before its RemoteEvent cannot jump ahead of the visual credit.
 p.recentSales=p.recentSales or {}
 table.insert(p.recentSales,receipt)
 if #p.recentSales>6 then table.remove(p.recentSales,1) end
 RS.MiningAway.Sale:FireClient(p.player,receipt)
end
local function serviceDeliveries(p: any)
 if not healthy(p) or not characterRoot(p) or now<(p.nextDeliveryAction or 0) then return end
 local run=data(p).run
 for _,d in ipairs(p.drones) do
  local manifest=run.deliveries[d.id]
  local destination=scene.runStart and scene.packStation.Position or logistics:storagePosition(p) or (scene.converter or scene.packStation).Position
  if d.hp>0 and manifest and d.deliveryArrived and d.deliveryId==manifest.id and (d.pos-destination).Magnitude<=12 then
   local tx,runId,id=manifest.id,run.id,d.id
   p.nextDeliveryAction=now+.4
   transact(p,'deliveryFinish:'..tx,function(copy)
    if scene.runStart then
     local ok,result=Pro.finishDelivery(copy,id,prices,tx,runId)
     if ok then return result end;return nil,result
    end
    local parcel=copy.run.deliveries[id]
    if copy.run.id~=runId or not parcel or parcel.id~=tx or parcel.runId~=runId then return nil,'Delivery changed' end
    local accepted=Logistics.depositInto(copy,parcel.cargo)
    for mineral,units in pairs(parcel.cargo) do
     local remainder=units-(accepted[mineral] or 0)
     if remainder>0 then copy.run.logistics.pendingCargo[mineral]=(copy.run.logistics.pendingCargo[mineral] or 0)+remainder end
    end
    copy.run.deliveries[id]=nil
    return {droneId=id,id=tx,runId=runId,stored=true}
   end,function(result)
    local worker=drones[id]
    if worker and worker.owner==p.player.UserId then
     worker.deliveryArrived=false;worker.deliveryId=nil;worker.deliveryRequested=false
     worker.pickupAt=nil;worker.launchAt=nil;worker.unloadAt=nil
     worker.saleSerial=(worker.saleSerial or 0)+1;worker.saleAt=now
     worker.field=nil;worker.autoField=nil;worker.state='Collect'
     worker.collectAfter=now+(scene.runStart and Workshop.emptierCooldown(RoleConfig.Courier.PickupCooldown,data(p)) or RoleConfig.Courier.PickupCooldown)
    end
    if scene.runStart then
     scene.sendSaleReceipt(p,tx,result,false)
     local proceeds=result.quartz>0 and (' · +'..result.quartz..' Quartz') or ''
     if (p.shiftSeconds or 0)>0 then
      p.shiftReadyRun=result.runId
      proceeds..=' · Surge ready'
     end
     notice(p,scene.saleMilestoneNotice(p,result.quartz) or 'Emptier sold '..result.units..' cargo'..proceeds)
    end
    p.publishDirty=true
   end)
   return
  elseif d.role=='Courier' and d.hp>0 and d.deliveryRequested and not manifest and now>=(d.collectAfter or 0) then
   local hr=characterRoot(p)
   local ready=scene.emptierReady(d,data(p))
   if not scene.runStart then
    ready=ready and (d.pos-hr.Position).Magnitude<=RoleConfig.Courier.PickupDistance
     and d.pickupAt and now-d.pickupAt>=RoleConfig.Courier.PickupHold
     and los(d.pos,hr.Position,hr.Parent,{droneFolder})
   end
   if not ready then d.deliveryRequested=false;d.pickupAt=nil
   else
    local tx,runId,id=Http:GenerateGUID(false),run.id,d.id
    p.nextDeliveryAction=now+1
    transact(p,'deliveryBegin:'..tx,function(copy)
     if not scene.emptierReady(d,copy) then return nil,'Courier is waiting for cargo' end
     local batch=scene.runStart and Workshop.emptierBatch(copy) or d.stats.courierCapacity or RoleConfig.Courier.BatchUnits
     local ok,result=Pro.beginDelivery(copy,id,tx,runId,batch,scene.runStart~=nil,scene.runStart~=nil);if ok then return result end;return nil,result
    end,function(result)
     p.nextEmptierPlan=nil
     local worker=drones[id]
     if worker and worker.owner==p.player.UserId then
      release(worker);worker.deliveryId=result.id;worker.deliveryArrived=false
      worker.state=scene.runStart and 'Deliver' or 'Launch';worker.launchAt=not scene.runStart and now or nil
      worker.unloadAt=nil;worker.deliveryRequested=false
     end
     p.publishDirty=true
    end)
    return
   end
  end
 end
end
-- The ground sell kiosk's back counter, on the field side (ShopStands.groundSell).
function scene.groundSellBack()
 local g=scene.groundSell
 local back=g and g.Parent and g.Parent:FindFirstChild('GroundSellBack')
 return back and back:IsA('BasePart') and back or nil
end
local function sellBackpack(p: any,automatic: boolean?)
 -- (The intro: the sell station opens once the bag is full.)
 if not scene.introOpen(p,'sell') then return end
 if activeAssault(p) then
  if not automatic then notice(p,'Recall your fighting drones before selling.') end
  return
 end
 local target
 if not automatic then
  local origin=characterRoot(p).Position
  local nearest=math.huge
  for _,entry in ipairs({{scene.converter or scene.packStation,18},{scene.packStation,20},{shopStations.Quartz,20},{scene.groundSell,20},{scene.groundSellBack(),20}}) do
   local station,radius=entry[1],entry[2]
   if not station then continue end
   local distance=(station.Position-origin).Magnitude
   if distance<radius and distance<nearest then
    nearest=distance
    target=station.Position+Vector3.yAxis*(station.Size.Y*.5+.3)
   end
  end
  if not target then notice(p,'Walk to a SELL counter to sell.');return end
 end
 if Pro.cargoUnits(data(p))==0 then
  if not automatic then notice(p,'Your backpack is empty.') end
  return
 end
 local tx,runId=Http:GenerateGUID(false),data(p).run.id
 transact(p,'sell:'..tx,function(copy)
  local ok,result=Pro.sell(copy,prices,tx,runId)
  if ok then return result end;return nil,result
 end,function(result)
  p.nextEmptierPlan=nil
  p.tutorialSold=true
  scene.orderTick(p,'sell',result.quartz)
  scene.sendSaleReceipt(p,tx,result,not automatic,target,automatic and scene.flatFields)
  if automatic then
   local amounts={}
   for _,key in ipairs(Shops.ORDER) do
    local n=key=='Quartz' and result.quartz or result.cargo[key]
    if n and n>0 then table.insert(amounts,tostring(n)..' '..key) end
   end
   notice(p,scene.saleMilestoneNotice(p,result.quartz) or (not scene.flatFields and 'Auto Sell · +'..table.concat(amounts,', ')) or '')
  else
   notice(p,'')
  end
  p.publishDirty=true
 end)
end
-- Gems on the tether rope (client GemTether; owner, Nov 25: "the tether
-- should just have them be dragged behind you and then you have to drop
-- them off at a sell station"). Every TOW_PING the client names the gems it
-- tows. A gem is yours to tow once it is in your run, still there, and the
-- first time within VACUUM_GEM_REACH of you; after that it goes wherever you
-- go while the pings keep coming (scene.oreExpired holds it). Standing at a
-- sell station (the stations and radii sellBackpack uses), every towed gem
-- is credited onto the counter and the backpack is sold with it.
local TOW_MAX=8
function scene.towGems(p,payload)
 if scene.introStep(p) then return end -- (Dec 6: nor towing gems)
 local hr=characterRoot(p)
 if not hr or not healthy(p) or type(payload)~='table' or type(payload.ids)~='table' then return end
 local towed={}
 for n=1,math.min(#payload.ids,TOW_MAX) do
  local id=payload.ids[n]
  local drop=R.finite(id) and id%1==0 and pickups[id]
  if drop and drop.digTier and drop.raw and drop.owner==p.player.UserId and drop.runId==data(p).run.id and drop.part.Parent and drop.units>0 then
   local held=drop.towedBy==p and now-(drop.towedAt or 0)<6
   if held or (hr.Position-Vector3.new(drop.x,drop.y,drop.z)).Magnitude<=VACUUM_GEM_REACH then
    drop.towedBy=p;drop.towedAt=now
    -- Towed through a front, the gem takes its mark (and shows it).
    local marks=bit32.bor(drop.modifiers or 0,scene.weatherMark())
    if marks~=(drop.modifiers or 0) then drop.modifiers=marks;drop.part:SetAttribute('RockModifiers',marks) end
    table.insert(towed,{drop=drop,id=id})
   end
  end
 end
 if #towed==0 or activeAssault(p) then return end
 local target,nearest
 for _,entry in ipairs({{scene.converter or scene.packStation,18},{scene.packStation,20},{shopStations.Quartz,20},{scene.groundSell,20},{scene.groundSellBack(),20}}) do
  local station,radius=entry[1],entry[2]
  if station then
   local distance=(station.Position-hr.Position).Magnitude
   if distance<radius and (not nearest or distance<nearest) then
    nearest=distance;target=station.Position+Vector3.yAxis*(station.Size.Y*.5+.3)
   end
  end
 end
 if not target then return end
 for _,t in ipairs(towed) do scene.creditOreDrop(p,t.drop,t.id,target,true,true) end
 sellBackpack(p,false)
end
local function validPayload(payload)
 return type(payload)=='table' and type(payload.txId)=='string' and #payload.txId>=1 and #payload.txId<=100 and type(payload.runId)=='string' and #payload.runId<=100
end
local offerReceiptSerial=0
local function offerReply(pl: any,payload: any,status: string,reason: string)
 if not validPayload(payload) or type(payload.offerId)~='string' or #payload.offerId>160 then return end
 local gui=pl:FindFirstChildOfClass('PlayerGui');if not gui then return end
 offerReceiptSerial=offerReceiptSerial%1000000000+1
 gui:SetAttribute('MA_OfferReceipt',Http:JSONEncode({txId=payload.txId,runId=payload.runId,offerId=payload.offerId,status=status,reason=reason,serial=offerReceiptSerial}))
end
local function committedOffer(p: any,payload: any): (boolean,boolean)
 if not p or not validPayload(payload) then return false,false end
 for _,receipt in ipairs(p.session.receipts or {}) do
  local result=receipt.result
  if receipt.id=='choose:'..payload.txId and type(result)=='table' then
   local same=result.offerId==payload.offerId and result.runId==payload.runId and result.index==payload.index and result.selectedDroneId==payload.targetDroneId
   return same,not same
  end
 end
 return false,false
end
local function offerUnavailable(p: any,pl: any,payload: any,reason: string)
 if committedOffer(p,payload) then offerReply(pl,payload,'accepted','Card installed')
 elseif validPayload(payload) and p and p.pendingOfferTx==payload.txId then
  offerReply(pl,payload,'uncertain','Saving outcome is being checked')
 else offerReply(pl,payload,'rejected',reason) end
end
local function validCommandId(v)
 return type(v)=='string' and #v>0 and #v<=80 and v:match('^[%w_.:-]+$')~=nil
end
local function validDroneIntent(payload: any): boolean
 if type(payload)~='table' or not validCommandId(payload.requestId) then return false end
 if type(payload.runId)~='string' or #payload.runId>100 then return false end
 if type(payload.droneId)~='string' or #payload.droneId>160 then return false end
 return R.finite(payload.life) and payload.life%1==0
end
local function commandReply(pl: any,payload: any,status: any,reason: any,field: any,drone: any,resource: any,slot: any)
 if type(payload)~='table' or not validCommandId(payload.requestId) then return end
 local gui=pl:FindFirstChildOfClass('PlayerGui');if not gui then return end
 local count,available=0,0
 local p=profiles[pl.UserId]
 if field and p then
  for _,d in ipairs(p.drones) do if d.hp>0 and d.field==field.id then count=count+1 end end
  if playerCanMine(p,field) then for _,r in ipairs(field.resources) do
   if not r.paid and r.hp>0 and now>=r.readyAt then local used=0;for _ in pairs(r.slots) do used=used+1 end;available=available+math.max(0,r.limit-used) end
  end end
 end
 local state={requestId=payload.requestId,status=status,reason=reason,fieldId=field and field.id or nil,assignedCount=count,availableSlots=available,phase=field and field.e.phase or nil,droneId=drone and drone.id or nil,life=drone and drone.life or nil,resourceId=resource and resource.id or nil,slot=slot}
 gui:SetAttribute('MA_CommandState',Http:JSONEncode(state))
end
function scene.syncRuntimeFleet(p)
 for slot,owned in ipairs(scene.runtimeFleet(p)) do
  if not drones[owned.id] then snapshotDrone(spawnDrone(p,owned,slot)) end
 end
end
local function chooseCard(p: any,pl: any,payload: any)
   if type(payload.offerId)~='string' or #payload.offerId>160 or not R.finite(payload.index) or payload.index%1~=0 or payload.index<1 or payload.index>3 or (payload.targetDroneId~=nil and (type(payload.targetDroneId)~='string' or #payload.targetDroneId>100)) then offerReply(pl,payload,'rejected','Invalid choice');return end
   p.pendingOfferTx=payload.txId
   local started=transact(p,'choose:'..payload.txId,function(copy: any)
    local ok: boolean,r: any=Ca.select(copy,payload.offerId,payload.index,payload.txId,payload.runId,{atDepot=true,activeEncounter=false,targetDroneId=payload.targetDroneId});if ok then return r end;return nil,r
   end,function(result)
    scene.syncRuntimeFleet(p)
    refreshStats(p)
    local stars=result.stars or 0
    notice(p,stars>0 and ((result.selectedDroneId and (result.card.title..' fitted to '..result.card.targetName) or 'Upgrade installed')..' · +'..stars..' '..(stars==1 and 'Star' or 'Stars')) or 'Upgrade installed')
   end,function(status,reason) if status~='uncertain' then p.pendingOfferTx=nil end;offerReply(pl,payload,status,reason) end)
   if not started then p.pendingOfferTx=nil;offerReply(pl,payload,'rejected','Profile busy; try again') end
end
local function executePrestige(p: any,pl: any,payload: any)
 if true then return end -- Prestige is off for now (owner, Dec 1).
 if payload.confirm~=true or type(payload.droneType)~='string' or #payload.droneType>24 or not atStation(p,scene.prestigeStation,15) then return end
 local function applyPrestige(copy: any): (any, any)
  local context: any={atDepot=true,activeEncounter=activeAssault(p),confirmed=true,droneType=payload.droneType}
  local ok: boolean,result: any=Pro.prestige(copy,payload.txId,payload.runId,context)
  if ok then return result end
  return nil,result
 end
 transact(p,'prestige:'..payload.txId,applyPrestige,function(result)
  for _,field in ipairs(patches) do local u=field.e.users[pl.UserId];if u then R.removeUser(field.e,pl.UserId,u.runId) end end
  p.oreQueue={};p.workField=nil;p.shiftReadyRun=nil;scene.clearSquare(p)
  p.testFleet=nil
  RoleEffects.ClearAbility(pl.UserId);rebuildFleet(p);logistics:refresh(p);scene.applyWalkSpeed(p)
  p.player:SetAttribute('MA_DroneReward',Http:JSONEncode(result))
 end)
end
local packDelivery=PackDelivery.new({
 root=root, players=Players, getClock=function() return now end, home=home, station=scene.packStation, healthy=healthy,
 inAssault=activeAssault, characterRoot=characterRoot,
 requireGround=scene.runStart~=nil and root:GetAttribute('EditableMap')==true,
 groundHeight=function(x,z) return logisticsTerrain:surface(x,z) end,
 offer=function(p) return data(p).run.pendingOffer end,
 open=function(p,id,outcome)
  if not transact(p,'open:'..id,function(copy)
   local ok,result=Ca.open(copy,id)
   if ok then return result end
   return nil,result
  end,nil,outcome) then outcome('rejected') end
 end,
})
local packPrompt=scene.packStation:FindFirstChildWhichIsA('ProximityPrompt')
local function economyAction(p: any,pl: any,action: string,payload: any,previewCounter: BasePart?): boolean
 if not validPayload(payload) or payload.runId~=data(p).run.id or activeAssault(p) then
  if action=='ChooseCard' then offerReply(pl,payload,'rejected','Run changed or assault active') end
  return false
 end
 if action=='ChooseCard' and not atStation(p,scene.packStation,24) then
  notice(p,'Return to the Pack Counter to choose your upgrade.')
  if action=='ChooseCard' then offerReply(pl,payload,'rejected','Return to the depot') end
  return false
 end
 if action=='BuyPack' then
  if not R.finite(payload.packIndex) or payload.packIndex%1~=0 then return false end
  local station=previewCounter or scene.packStation
  if not atStation(p,station,previewCounter and 8 or 12) then return false end
  local function buyCard(copy: any): (any, any)
   -- Someone who digs gets the dig pool (Workshop.DIG_DRAFT): upgrades that change digging.
   local digger=scene.dig~=nil and (p.digging or p.digLeftAt~=nil)
   local options: any={expectedPackIndex=payload.packIndex,atDepot=true,activeEncounter=false,crystalRun=scene.runStart~=nil,dig=digger,legendaryPreview=previewCounter~=nil and inStudio}
   local ok: boolean,result: any=Ca.buy(copy,payload.txId,payload.runId,options)
   if ok then return result end
   return nil,result
  end
  local origin=characterRoot(p).Position
  transact(p,'buy:'..payload.txId,buyCard,function()
   local buyer=characterRoot(p)
   local position=buyer and (buyer.Position-station.Position).Magnitude<12 and buyer.Position or origin
   packDelivery:spawn(p,data(p).run.pendingOffer,position,now,previewCounter)
  end)
 elseif action=='ChooseCard' then
  chooseCard(p,pl,payload)
 else
  executePrestige(p,pl,payload)
 end
 return true
end
if packPrompt then packPrompt.Triggered:Connect(function(pl)
 local p=profiles[pl.UserId]
 if not healthy(p) or p.player~=pl or not atStation(p,scene.packStation,12) or activeAssault(p) or now<(p.nextPackPress or 0) then return end
 p.nextPackPress=now+.45
 local run=data(p).run
 local offer=run.pendingOffer
 if offer then
  if offer.opened~=false then pl:SetAttribute('MA_ShowOffer',Http:GenerateGUID(false))
  else packDelivery:spawn(p,offer,characterRoot(p).Position,now);notice(p,'Open your delivered pack beside the counter.') end
  return
 end
 economyAction(p,pl,'BuyPack',{txId=Http:GenerateGUID(false),runId=run.id,packIndex=run.packIndex})
end) end
do
 local stand=scene.map:FindFirstChild('LegendaryPreviewStand')
 local counter=stand and stand:FindFirstChild('Counter')
 if stand and not inStudio then stand:Destroy()
 elseif counter and counter:IsA('BasePart') then
  local prompt=Instance.new('ProximityPrompt')
  prompt.Name='LegendaryPreviewPrompt';prompt.ActionText='Get free pack';prompt.ObjectText='Legendary Preview'
  prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
  prompt.MaxActivationDistance=8;prompt.RequiresLineOfSight=false;prompt.Parent=counter
  prompt.Triggered:Connect(function(pl)
   local p=profiles[pl.UserId]
   if not healthy(p) or p.player~=pl or not atStation(p,counter,8) or activeAssault(p) or now<(p.nextPackPress or 0) then return end
   p.nextPackPress=now+.45
   local run=data(p).run
   if run.pendingOffer then
    if run.pendingOffer.opened~=false then pl:SetAttribute('MA_ShowOffer',Http:GenerateGUID(false))
    else notice(p,'Open your waiting crate first.') end
    return
   end
   economyAction(p,pl,'BuyPack',{txId=Http:GenerateGUID(false),runId=run.id,packIndex=run.packIndex},counter)
  end)
 end
end
local function abilityContext(p,fieldId,operator,deployment)
 local function valid(id)
  local field=scene.patchById[id];local hr=characterRoot(p)
  return healthy(p) and hr~=nil and field~=nil and not activeAssault(p) and playerCanMine(p,field) and nearMiningField(hr.Position,field)
 end
 local state=deployment and deployment.state or p.ability
 local active=state and (state.burn or state.charge or state.swarm)
 local actor=operator or (active and active.actorId and drones[active.actorId])
 if not actor and not (active and active.actorId) then
  for _,d in ipairs(p.drones) do if d.hp>0 and (DroneRoles.isWorker(d.role) or DroneRoles.ability(d.role)) then actor=d;break end end
 end
 local hr=characterRoot(p);local origin=actor and actor.pos or (hr and hr.Position or home)
 if deployment then
  origin=deployment.position+Vector3.new(0,1,0)
  if deployment.temporary then actor={id=tostring(p.player.UserId)..':drop-gadget',owner=p.player.UserId,hp=1,life=1,role='Striker',pos=origin,
   owned={type='Blue'},stats={yieldMultiplier=1,geodeMultiplier=1,miningDPS=0}} end
 end
 local function unlocked(kind)
  if deployment then return kind==deployment.kind end
  if Shops.abilityUnlocked(data(p),kind) then return true end
  for _,d in ipairs(p.drones) do if d.hp>0 and DroneRoles.ability(d.role)==kind then return true end end
  return false
 end
 local function targetRecord(r)
  if not r or r.openReady or r.openingAt or r.geodeRejectedOwner==p.player.UserId or r.paid or r.hp<=0 or now<r.readyAt or not r.part.Parent then return nil end
  if r.field.cfg.SelectionOnly and not deployment and (not p.miningSquare or not scene.rockInSquare(p.miningSquare,r)) then return nil end
  if not deployment and actor and not sameRockType(actor,r) then return nil end
  if deployment then
   local offset=r.position-deployment.position;local radius=Consumables.ITEMS[deployment.kind].radius
   if offset.X*offset.X+offset.Z*offset.Z>radius*radius then return nil end
  end
  for id in pairs(r.slots) do local worker=drones[id];if not worker or worker.owner~=p.player.UserId then return nil end end
  -- Gadgets survey the current health-scaled body and actual cut height.
  local top=select(2,Feel.groundedRockFrame(r.position,r.part.Size,r.part:GetAttribute('GroundY'),r.stage,r.stageSeed,r.part:GetAttribute('CubicRock')==false,r.referenceCrystal,r.steady,r.variedPose))
  local click=deployment and deployment.kind=='Orbital' and deployment.targetId==r.id and deployment.position or r.position
  return {id=r.id,hp=r.hp,maxHP=r.maxHP,ground=r.part:GetAttribute('GroundY'),radius=math.max(.1,r.part.Size.X*.5),x=click.X,y=top,z=click.Z}
 end
 return {runId=data(p).run.id,fieldId=fieldId,origin={x=origin.X,y=origin.Y,z=origin.Z},
  orbiter=not deployment and actor and actor.role=='Orbiter' and scene.runStart~=nil,
  placement=deployment and {x=origin.X,y=origin.Y,z=origin.Z},selectedId=deployment and deployment.targetId,perks=deployment and {scrapBots=2} or Ca.abilityPerks(data(p)),unlocked=unlocked,
  valid=function(id) return actor~=nil and actor.hp>0 and actor.owner==p.player.UserId and valid(id) end,
  full=function() return false end,
  -- During a burn inspect only its fixed target. The normal ctx.hit path still
  -- performs a fresh authoritative obstruction query before every damage tick.
  target=function(id,field)
   local r=resources[id]
   if valid(field) and r and r.field.id==field then return targetRecord(r) end
   return nil
  end,
  targets=function(id,kind)
   local list={};if not valid(id) then return list end
   for _,r in ipairs(scene.patchById[id].resources) do
    local target=targetRecord(r)
    if target then
     -- Survey the same vertical path that the authoritative orbital hit uses.
     -- A taller blocked crystal must not starve reachable work forever. Tiny
     -- scrap miners keep their normal nearby target list and contact checks.
     if kind~='Orbital' or abilityLineOfSight(p,Vector3.new(target.x,target.y+DroneAbilities.ORBITAL_ORIGIN_HEIGHT,target.z),r) then
      table.insert(list,target)
     end
    end
   end
   return list
  end,
  hit=function(id,damage,_kind,from)
   local resource=resources[id]
   if not resource or not actor or actor.hp<=0 or not valid(resource.field.id) or type(from)~='table' or not targetRecord(resource) then return false end
   if not R.finite(from.x) or not R.finite(from.y) or not R.finite(from.z) then return false end
   local accepted=hitResource(actor,resource,math.min(damage,resource.maxHP+10),false,nil,Vector3.new(from.x,from.y,from.z),deployment and 'Consumable' or nil,_kind=='Orbital' and {toolKind='Melt',point=Vector3.new(from.x,resource.part.Position.Y,from.z),noScar=scene.runStart~=nil and actor.role=='Orbiter'} or nil)
   if accepted and not scene.runStart then scene.hazards:beam(Vector3.new(from.x,from.y,from.z),resource.part.Position,7,'laser') end
   if accepted and deployment and deployment.finishTemporary then
    deployment.finishTemporary(true);deployment.finishTemporary=nil
   end
   if accepted and deployment and not deployment.temporary and Consumables.accept(data(p).consumables) then p.dirty=true;p.publishDirty=true end
   return accepted,resource.paid==true
  end,
  emit=function(event) RoleEffects.Ability(deployment and (tostring(p.player.UserId)..':tool') or p.player.UserId,event,scene.droneTemplate) end}
end
-- The Crystal Run game uses the drone workflow. Legacy fixtures still load
-- the equipment services, and stored inventory stays valid for old saves.
if not scene.runStart then
 consumableService=ConsumableService.new({data=data,healthy=healthy,saveHealthy=function(p) return store:healthy(p.session) end,
  notice=notice,transact=transact,abilities=DroneAbilities,effects=RoleEffects,root=root,now=function() return now end,
  context=function(p,record) return abilityContext(p,record.fieldId,nil,record) end,
  placement=function(p,payload)
   if not R.finite(payload.fieldId) or payload.fieldId%1~=0 or not R.finite(payload.x) or not R.finite(payload.z)
    or math.abs(payload.x)>100000 or math.abs(payload.z)>100000 then return nil,'Choose a position inside a mining field' end
   local field=scene.patchById[payload.fieldId];local hr=characterRoot(p)
   if not field or not hr or activeAssault(p) or not playerCanMine(p,field) or not nearMiningField(hr.Position,field) then return nil,'Use tools beside an unlocked, unguarded field' end
   local localPoint=field.part.CFrame:PointToObjectSpace(Vector3.new(payload.x,field.center.Y,payload.z))
   if math.abs(localPoint.X)>field.part.Size.X*.5 or math.abs(localPoint.Z)>field.part.Size.Z*.5 then return nil,'Place the tool inside the field' end
   local ground=field.part.CFrame:PointToWorldSpace(Vector3.new(localPoint.X,field.part.Size.Y*.5,localPoint.Z))
   local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include
   params.FilterDescendantsInstances={field.part,workspace.Terrain}
   local surface=workspace:Raycast(ground+Vector3.new(0,40,0),Vector3.new(0,-80,0),params)
   if surface then ground=surface.Position end
   if (hr.Position-ground).Magnitude>60 or not los(hr.Position,ground+Vector3.new(0,1.5,0),field.part,{droneFolder,p.player.Character}) then return nil,'Move closer to a clear placement spot' end
   return ground
  end})
 scene.toolRandom=Random.new()
 scene.fieldTools=ToolRules.Service.new({world=root,players=profiles,resources=resources,debris=Debris,healthy=healthy,
  root=characterRoot,run=function(p) return data(p).run.id end,encode=function(v) return Http:JSONEncode(v) end,
  now=function() return now end,random=function() return scene.toolRandom:NextNumber() end,notice=notice,hazards=scene.hazards,
  stock=function(p,kind) return data(p).consumables.counts[kind] or 0 end,
  eligible=function(p,r,position)
   if now<r.readyAt or not playerCanMine(p,r.field) or not nearMiningField(position,r.field) or activeAssault(p) then return false end
   for id in pairs(r.slots) do local worker=drones[id];if not worker or worker.owner~=p.player.UserId then return false end end
   return true
  end,
  gadget=function(p,item,target,point)
   if not item.saved then
    return consumableService:drop(p,item.kind,target,point,function(used) scene.fieldTools:finishGadget(p,item,used) end)
   end
   local profile=data(p)
   return consumableService:command(p,{kind=item.kind,runId=profile.run.id,version=profile.consumables.version,txId=Http:GenerateGUID(false),fieldId=target.field.id},point,target.id)
  end,
  clear=function(from,to,character,target) return los(from,to,target,{droneFolder,character}) end,
  cast=function(from,to,radius,character)
   if (to-from).Magnitude<1e-6 then return nil end
   local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
   params.FilterDescendantsInstances={droneFolder,character,root.FieldTools,root.ToolImpacts}
   if radius==0 then return workspace:Raycast(from,to-from,params) end
   return workspace:Spherecast(from,radius,to-from,params)
  end,
  hit=function(p,r,amount,origin,kind,point)
   -- Equipment works without borrowing a live drone or changing its orders.
   local actor={id=tostring(p.player.UserId)..':field-tool',owner=p.player.UserId,hp=1,life=1,role='Striker',pos=origin,
    owned={type='Blue'},stats={yieldMultiplier=1,geodeMultiplier=1,miningDPS=0}}
   return hitResource(actor,r,amount,false,nil,origin,'FieldTool',{consumable=true,toolKind=kind,point=point})
  end})
end
do
 local function finishAbility(p,token,context)
  local charge=p.ability.charge
  local ok,reason=DroneAbilities.confirm(p.ability,token,now,context)
  if ok then
   if p.ability.swarm and charge then p.ability.swarm.actorId=charge.actorId end
   data(p).run.abilityCooldowns=Pro.clone(p.ability.cooldowns);p.dirty=true
  end
  p.publishDirty=true;return ok,reason
 end
 roleAbilityStep=function(d,p,hr,dt)
  d.mining=false
  local kind=DroneRoles.ability(d.role);local field=workingField(p,hr)
  if scene.runStart and kind=='Orbital' and not p.miningSquare then followRole(d,p,hr,dt);return end
  if not field or field.junk then followRole(d,p,hr,dt);return end
  p.ability=p.ability or DroneAbilities.new(data(p).run.abilityCooldowns,data(p).run.id)
  local ability=p.ability;local charge=ability.charge
  if now<(ability.cooldowns[kind] or 0) and not (charge and charge.actorId==d.id)
   and not (kind=='Orbital' and ability.burn and ability.burn.actorId==d.id)
   and not (kind=='Scrap' and ability.swarm and ability.swarm.actorId==d.id) then
   followRole(d,p,hr,dt,kind=='Orbital' and 'OrbitalCool' or 'SwarmCool');return
  end
  local context=abilityContext(p,field.id,d)
  if charge and charge.actorId==d.id then
   d.state=kind=='Orbital' and 'OrbitalCharge' or 'SwarmDeploy'
   if now>=charge.readyAt then finishAbility(p,charge.token,context) end
  elseif kind=='Orbital' and ability.burn and ability.burn.actorId==d.id then d.state='OrbitalBurn'
  elseif kind=='Scrap' and ability.swarm and ability.swarm.actorId==d.id then d.state='SwarmActive'
  elseif now<(ability.cooldowns[kind] or 0) then d.state=kind=='Orbital' and 'OrbitalCool' or 'SwarmCool'
  else d.state=kind=='Orbital' and 'OrbitalSurvey' or 'SwarmReady' end
  local goal
  if kind=='Orbital' then
   local target=ability.burn and ability.burn.actorId==d.id and resources[ability.burn.targetId] or (charge and charge.actorId==d.id and resources[charge.targetId]) or nil
   if not target and (d.surveyField~=field.id or now>=(d.nextSurveyAt or 0)) then
    d.surveyField=field.id;d.nextSurveyAt=now+C.Snapshot;d.surveyTargetId=nil
    local largest=-1
    for _,node in ipairs(context.targets(field.id,'Orbital')) do
     if node.maxHP>largest or node.maxHP==largest and node.id<target.id then target=resources[node.id];largest=node.maxHP end
    end
    d.surveyTargetId=target and target.id or nil
   end
   if not target then target=d.surveyTargetId and resources[d.surveyTargetId] end
   if target and (target.paid or target.hp<=0 or not target.part.Parent) then target=nil end
   goal=target and target.position+Vector3.new(0,math.max(12,target.fullSize.Y*.5+7),0) or hr.Position+Vector3.new(4,10,0)
  else goal=hr.Position+Vector3.new(4,4,-3) end
  move(d,goal,dt)
  -- Hardware performs the normal server gadget, sharing its saved cooldown and
  -- completing its charge automatically without a timing minigame.
  if not ability.charge and not (kind=='Orbital' and ability.burn) and not (kind=='Scrap' and ability.swarm) and now>=(ability.cooldowns[kind] or 0) and (d.pos-goal).Magnitude<1 then
   if kind=='Orbital' then
    if not d.surveyTargetId then return end
    context.selectedId=d.surveyTargetId
   end
   local ok=DroneAbilities.begin(ability,kind,now,context)
   if ok then ability.charge.actorId=d.id;ability.charge.automatic=true;p.publishDirty=true end
  end
 end
end
local function miningAbility(p,payload)
 if type(payload)~='table' or payload.runId~=data(p).run.id or (payload.kind~='Orbital' and payload.kind~='Scrap') or not R.finite(payload.fieldId) or payload.fieldId%1~=0 or not scene.patchById[payload.fieldId] then return end
 if payload.op~='begin' then return end
 p.ability=p.ability or DroneAbilities.new(data(p).run.abilityCooldowns,data(p).run.id)
 local context=abilityContext(p,payload.fieldId)
 local ok,reason=DroneAbilities.begin(p.ability,payload.kind,now,context)
 if ok then data(p).run.abilityCooldowns=Pro.clone(p.ability.cooldowns);p.dirty=true end
 notice(p,reason);p.publishDirty=true
end
local function buyShopUpgrade(p,pl,payload)
 if not validPayload(payload) or payload.runId~=data(p).run.id or activeAssault(p) then return end
 if not atStation(p,shopStations.Quartz,15) then notice(p,'Visit the Quartz Workshop.');return end
 transact(p,'shop:'..payload.txId,function(copy)
  local ok,result=Ca.upgrade(copy,payload.upgradeId,payload.level,payload.txId,payload.runId,{atDepot=true,activeEncounter=false})
  if ok then return result end;return nil,result
 end,function(result) refreshStats(p);notice(p,result.title..' · '..result.level..'×');p.publishDirty=true end)
end
-- Gear (Shops.GEAR): permanent, bought with money at either hub shop stand.
function scene.buyGear(p,payload)
 if not validPayload(payload) or payload.runId~=data(p).run.id or activeAssault(p) then return end
 if scene.introStep(p) then notice(p,'Not yet');return end
 -- (The shops, Shops.STORES: bought at the shop you stand at, if your
 -- drones have opened it.)
 local store=type(payload.store)=='string' and Shops.STORE_BY_ID[payload.store] and payload.store or nil
 if not (store and atStation(p,shopStations[store],20)) then notice(p,'Visit a shop.');return end
 if not Shops.storeOpen(store,p.droneCount or 0) then local st=Shops.STORE_BY_ID[store];notice(p,'The '..st.title..' opens at '..st.drones..' drone cores');return end
 transact(p,'gear:'..payload.txId,function(copy)
  local before=Shops.gearLevel(copy,'crew')
  local ok,result=Shops.buyGear(copy,payload.upgradeId,payload.level,payload.txId,payload.runId,payload.count,store,p.droneCount or 0)
  -- (A replayed receipt changes no level, so it adds no miner.)
  if ok and result.id=='crew' then for _=1,Shops.gearLevel(copy,'crew')-before do Pro.addMiner(copy) end end
  if ok then return result end;return nil,result
 end,function(result)
  if result.id=='miner' then scene.syncRuntimeFleet(p);scene.tutorialTick(p) end
  if result.id=='crew' then scene.syncRuntimeFleet(p) end
  local bought=Shops.GEAR_BY_ID[result.id]
  if bought and bought.line=='boots' then scene.applyWalkSpeed(p) end
  if bought and bought.line=='pick' then p.pickBreaks=0;p.player:SetAttribute('MA_PickCount',Shops.pick(data(p)).every or nil) end
  refreshStats(p)
  if p.digging then p.player:SetAttribute('MA_DigPlotSize',Shops.gearValue(data(p),'plot')) end
  p.player:SetAttribute('MA_GearBought',result.id..':'..result.level)
  p.publishDirty=true
 end)
end
-- The Stock Shop (Shops.STOCK): one shell off this round's shelf.
function scene.buyStock(p,payload)
 -- (Owner, Dec 8: "cant buy first drone ... nothing happens": a refusal
 -- here said nothing. Each says why now, and the Output has it.)
 local function refuse(why) print('[Shell Shop] '..p.player.Name..' refused: '..why);notice(p,why) end
 if not validPayload(payload) or payload.runId~=data(p).run.id then refuse('Shop out of date, try again');return end
 if activeAssault(p) then refuse('Not while your drones are fighting');return end
 -- (Dec 6: the Drone and every shell are bought at the shell shop.)
 local line=type(payload.shellId)=='string' and Shops.STOCK_BY_ID[payload.shellId]
 if not line then refuse('Unknown shell');return end
 if not scene.introOpen(p,'stock') then refuse('Not yet');return end
 if not atStation(p,shopStations.Stock,20) then refuse('Visit the Shell Shop.');return end
 scene.itemBodies(p) -- (the bay's bodies are laid out before a drone is added to them)
 local round=Shops.stockRound(os.time())
 print('[Shell Shop] '..p.player.Name..' buying '..line.id)
 local started=transact(p,'stock:'..payload.txId,function(copy)
  local ok,result=Shops.buyStock(copy,payload.shellId,round,payload.round,payload.txId,payload.runId)
  if ok then return result end;return nil,result
 end,function(result)
  -- (Dec 4 night: a Drone is a bare body, a ball that follows you; a shell
  -- lies in the bay's backpack until you put it on one. Shops.STOCK.)
  scene.tutorialTick(p)
  if scene.helpers then scene.helpers:sync(p) end
  -- (Playtest, Dec 9: with 14 drones and three spare shells it still said
  -- buy one. A spare shell sends you to the bay instead.)
  if result.gear=='ball' then
   local loose=Shops.Items.looseShells(data(p),scene.itemGear(p),scene.itemFleet(p))
   local spare=false
   for _,n in pairs(loose) do if n>0 then spare=true end end
   notice(p,spare and 'A drone! Give it a shell in the Drone Bay' or 'A drone! Now buy it a Mining Shell')
  elseif scene.introStep(p)==nil then notice(p,result.title..' is in your drone bay') end
  refreshStats(p)
  p.player:SetAttribute('MA_GearBought',result.gear..':'..result.level)
  p.publishDirty=true
 end)
 if not started then refuse('Still saving, try again') end
end
-- The Deco Shop (Shops.Decor; owner, Dec 8: "add a rotating deco shop like
-- grow a garden"): one thing off this round's shelf, into your decor box.
function scene.buyDecor(p,payload)
 if not validPayload(payload) or payload.runId~=data(p).run.id then return end
 local item=type(payload.id)=='string' and Shops.Decor.BY_ID[payload.id]
 if not item then return end
 if not scene.introOpen(p,'decor') then notice(p,'Not yet');return end
 if not atStation(p,scene.decorStation,20) then notice(p,'Visit the Deco Shop.');return end
 local round=Shops.Decor.round(os.time())
 transact(p,'decor:'..payload.txId,function(copy)
  local ok,result=Shops.Decor.buy(copy,payload.id,round,payload.round,payload.txId,payload.runId)
  if ok then return result end;return nil,result
 end,function(result)
  notice(p,result.name..' is in your decor box. Place it on your plot')
  p.player:SetAttribute('MA_DecorBought',result.id..':'..os.clock())
  refreshStats(p)
  p.publishDirty=true
 end)
end
-- Paying in Robux (Shops.Robux; owner, Dec 9: "deco and shells should be
-- able to be bought with robux IF IN STOCK"; "all stuff in shops too", and
-- money from the HUD's SHOP square). The press asks (scene.robuxAsk): the
-- same buy is tried on a copy of the save, with every check the cash price
-- has but the money, at the shop you stand at; if it would go through, what
-- you asked for is saved (profile.robuxAsk) and Roblox's prompt goes up for
-- that price's product. The receipt (ProcessReceipt) does the buy for real
-- under the purchase's own id, so a receipt Roblox sends twice buys once.
-- If the thing can no longer be had when the receipt comes (bought with cash
-- meanwhile, a full bay), its cash price is paid instead.
-- The buy itself, on a profile copy: ok, result.
function scene.robuxTry(p,copy,ask,tx)
 local R=Shops.Robux
 if ask.kind=='Gear' then
  local before=Shops.gearLevel(copy,'crew')
  local ok,result=Shops.buyGear(copy,ask.id,ask.level,tx,copy.run.id,1,ask.store,p.droneCount or 0,true)
  if ok and ask.id=='crew' then for _=1,Shops.gearLevel(copy,'crew')-before do Pro.addMiner(copy) end end
  return ok,result
 elseif ask.kind=='Stock' then
  return Shops.buyStock(copy,ask.id,ask.round,ask.round,tx,copy.run.id,true)
 elseif ask.kind=='Decor' then
  return Shops.Decor.buy(copy,ask.id,ask.round,ask.round,tx,copy.run.id,true)
 elseif ask.kind=='Cash' then
  if not R.CASH_BY_ID[ask.id] or type(ask.cash)~='number' or ask.cash<=0 then return false,'Unknown pack' end
  for i=#copy.receipts,1,-1 do if copy.receipts[i].id==tx then return true,copy.receipts[i].result end end
  copy.run.wallet.Quartz+=ask.cash;copy.run.credits=copy.run.wallet.Quartz
  local result={id=ask.id,cash=ask.cash,title=R.CASH_BY_ID[ask.id].title,runId=copy.run.id}
  table.insert(copy.receipts,{operation='RobuxCash',id=tx,runId=copy.run.id,result=result})
  while #copy.receipts>64 do table.remove(copy.receipts,1) end
  return true,result
 end
 return false,'Unknown'
end
function scene.robuxAsk(p,payload)
 local R=Shops.Robux
 if not validPayload(payload) or payload.runId~=data(p).run.id or p.busy then return end
 if p.robuxWaiting and os.clock()-p.robuxWaiting<30 then return end
 local profile=data(p)
 local ask={kind=payload.kind,id=type(payload.id)=='string' and payload.id or ''}
 local cash
 if ask.kind=='Gear' then
  local entry=Shops.GEAR_BY_ID[ask.id]
  local store=type(payload.store)=='string' and Shops.STORE_BY_ID[payload.store] and payload.store or nil
  if not (entry and store) or scene.introStep(p) then return end
  if not atStation(p,shopStations[store],20) then notice(p,'Visit a shop.');return end
  ask.store=store;ask.level=Shops.gearLevel(profile,ask.id)
  cash=Shops.gearPrice(entry,ask.level)
 elseif ask.kind=='Stock' then
  local line=Shops.STOCK_BY_ID[ask.id]
  if not line or not scene.introOpen(p,'stock') then return end
  if not atStation(p,shopStations.Stock,20) then notice(p,'Visit the Shell Shop.');return end
  scene.itemBodies(p)
  ask.round=Shops.stockRound(os.time())
  if payload.round~=ask.round then notice(p,'Restocked; look again');return end
  cash=Shops.stockPrice(profile,line)
 elseif ask.kind=='Decor' then
  local item=Shops.Decor.BY_ID[ask.id]
  if not item or not scene.introOpen(p,'decor') then return end
  if not atStation(p,scene.decorStation,20) then notice(p,'Visit the Deco Shop.');return end
  ask.round=Shops.Decor.round(os.time())
  if payload.round~=ask.round then notice(p,'Restocked; look again');return end
  cash=item.price
 elseif ask.kind=='Cash' then
  local pack=R.CASH_BY_ID[ask.id]
  if not pack or scene.introStep(p) then return end
  ask.cash=R.cashAmount(Shops,profile,pack);ask.tier=R.tierOf(pack.robux)
 else return end
 ask.tier=ask.tier or R.tierFor(cash)
 if not R.on(ask.tier) then notice(p,'Not for sale yet');return end
 if ask.kind~='Cash' then ask.cash=cash end
 -- Would it go through? (On a copy; nothing is kept.)
 local ok,why=scene.robuxTry(p,Pro.clone(profile),ask,'robuxtry:'..Http:GenerateGUID(false))
 if not ok then notice(p,tostring(why));return end
 ask.at=os.time()
 transact(p,'robuxask:'..Http:GenerateGUID(false),function(copy) copy.robuxAsk=ask;return {asked=true} end,function()
  p.robuxWaiting=os.clock()
  local okPrompt,err=pcall(function() game:GetService('MarketplaceService'):PromptProductPurchase(p.player,R.product(ask.tier)) end)
  if not okPrompt then p.robuxWaiting=nil;warn('[Robux] prompt: '..tostring(err)) end
 end)
end
do
 local Market=game:GetService('MarketplaceService')
 Market.PromptProductPurchaseFinished:Connect(function(userId)
  local p=profiles[userId];if p then p.robuxWaiting=nil end
 end)
 Market.ProcessReceipt=function(info)
  local R=Shops.Robux
  local p=profiles[info.PlayerId]
  if not p or p.leaving or not store:healthy(p.session) then return Enum.ProductPurchaseDecision.NotProcessedYet end
  local tx='robux:'..tostring(info.PurchaseId)
  for _,receipt in ipairs(data(p).receipts) do if receipt.id==tx then return Enum.ProductPurchaseDecision.PurchaseGranted end end
  local ask=data(p).robuxAsk
  if not R.validAsk(ask) or R.product(ask.tier)~=info.ProductId then
   warn('[Robux] no request for product '..tostring(info.ProductId)..' from '..p.player.Name)
   return Enum.ProductPurchaseDecision.NotProcessedYet
  end
  local granted,done,result=false,false,nil
  local deadline=os.clock()+25
  local started=false
  while not started and os.clock()<deadline do
   started=transact(p,tx,function(copy)
    copy.robuxAsk=nil
    local ok,res=scene.robuxTry(p,copy,ask,tx)
    if ok then return res end
    -- (Gone since the prompt: its cash price instead.)
    local cash=math.max(0,tonumber(ask.cash) or 0)
    copy.run.wallet.Quartz+=cash;copy.run.credits=copy.run.wallet.Quartz
    local paid={id=ask.id,cash=cash,instead=true,why=tostring(res),runId=copy.run.id}
    table.insert(copy.receipts,{operation='RobuxCash',id=tx,runId=copy.run.id,result=paid})
    while #copy.receipts>64 do table.remove(copy.receipts,1) end
    return paid
   end,function(res) granted=true;result=res end,function() done=true end)
   if not started then task.wait(.5) end
  end
  while started and not done and os.clock()<deadline do task.wait(.1) end
  if not granted then return Enum.ProductPurchaseDecision.NotProcessedYet end
  -- What the shop's own buy does after.
  result=result or {}
  if result.instead then notice(p,'That one went, so you got its price: '..R.money(result.cash))
  elseif ask.kind=='Cash' then notice(p,'+'..R.money(result.cash or 0))
  elseif ask.kind=='Decor' then notice(p,(result.name or 'It')..' is in your decor box. Place it on your plot');p.player:SetAttribute('MA_DecorBought',ask.id..':'..os.clock())
  elseif ask.kind=='Stock' then scene.tutorialTick(p);if scene.helpers then scene.helpers:sync(p) end;notice(p,(result.title or 'It')..' is in your drone bay');p.player:SetAttribute('MA_GearBought',tostring(result.gear)..':'..tostring(result.level))
  elseif ask.kind=='Gear' then
   scene.syncRuntimeFleet(p)
   local bought=Shops.GEAR_BY_ID[ask.id]
   if bought and bought.line=='boots' then scene.applyWalkSpeed(p) end
   if bought and bought.line=='pick' then p.pickBreaks=0;p.player:SetAttribute('MA_PickCount',Shops.pick(data(p)).every or nil) end
   if p.digging then p.player:SetAttribute('MA_DigPlotSize',Shops.gearValue(data(p),'plot')) end
   p.player:SetAttribute('MA_GearBought',ask.id..':'..tostring(result.level))
  end
  refreshStats(p);p.publishDirty=true
  return Enum.ProductPurchaseDecision.PurchaseGranted
 end
end
-- Standing a thing from your box on your plot, or picking one up (the
-- client's build mode, DecorView). Only on your own plot, while you are on
-- or by it; saved with the profile.
function scene.decorReady(p,payload)
 if type(payload)~='table' or p.leaving or p.busy or not p.session then return false end
 local plot=p.plot
 if not plot or not plot.Parent or plot:GetAttribute('Owner')~=p.player.UserId then notice(p,'You need a plot');return false end
 local now=os.clock()
 if p.decorAt and now-p.decorAt<.15 then return false end
 p.decorAt=now
 local c=Config.PlotDisplays.frame(plot)
 local hr=characterRoot(p)
 if not (c and hr) or Vector3.new(hr.Position.X-c.X,0,hr.Position.Z-c.Z).Magnitude>90 then notice(p,'Go to your plot');return false end
 return true
end
function scene.placeDecor(p,payload)
 if not scene.decorReady(p,payload) then return end
 local ok,why=Shops.Decor.place(data(p),payload.id,tonumber(payload.x),tonumber(payload.z),tonumber(payload.yaw))
 if not ok then notice(p,why);return end
 p.dirty=true;p.publishDirty=true
 scene.decorStep(p)
end
function scene.pickDecor(p,payload)
 if not scene.decorReady(p,payload) then return end
 local ok,why=Shops.Decor.pick(data(p),tonumber(payload.k))
 if not ok then notice(p,why);return end
 p.dirty=true;p.publishDirty=true
 scene.decorStep(p)
end
-- What stands on your plot (Shops.Decor.build): a Decor folder on it, each
-- thing a model named by its key, rebuilt only when it moves or changes.
function scene.decorStep(p)
 local plot=p.plot
 if not plot or not plot.Parent or plot:GetAttribute('Owner')~=p.player.UserId or not p.session then return end
 local s=Shops.Decor.state(data(p))
 local sig=Shops.Decor.signature(s.placed)
 local folder=plot:FindFirstChild('Decor')
 if p.decorSig==sig and folder then return end
 p.decorSig=sig;p.printSlots=nil
 local frame=Shops.Decor.frame(plot)
 if not frame then return end
 if not folder then folder=Instance.new('Folder');folder.Name='Decor';folder.Parent=plot end
 folder:SetAttribute('Owner',p.player.UserId);folder:SetAttribute('Floor',scene.plotFloor())
 local want={}
 for _,e in ipairs(s.placed) do
  local name=tostring(e.k)
  local line=e.id..':'..e.x..':'..e.z..':'..e.yaw
  want[name]=true
  local m=folder:FindFirstChild(name)
  if m and m:GetAttribute('Line')~=line then m:Destroy();m=nil end
  if not m then
   local ok,built=pcall(Shops.Decor.build,e.id)
   if ok and built then
    built.Name=name
    built:SetAttribute('Line',line);built:SetAttribute('DecorKey',e.k)
    built:PivotTo(Shops.Decor.cframe(frame,scene.plotFloor(),e.x,e.z,e.yaw))
    built.Parent=folder
   elseif not ok then warn('[Decor] '..tostring(built)) end
  end
 end
 for _,m in ipairs(folder:GetChildren()) do if not want[m.Name] then m:Destroy() end end
end
-- The shelf rolls again every five minutes; a Legendary or Mythic on it is
-- told to everyone (Grow a Garden's shout for a rare seed in stock).
task.spawn(function()
 local seen=Shops.Decor.round(os.time())
 while true do
  task.wait(1)
  local round=Shops.Decor.round(os.time())
  if round~=seen then
   seen=round
   local best=Shops.Decor.highlight(round)
   if best and best.tier>=5 then
    for _,q in pairs(profiles) do notice(q,'The Deco Shop has a '..best.name..'!') end
   end
  end
 end
end)
-- The rock folk (Shops.RockFolk; owner, Dec 8: rock npcs, one per zone,
-- with quests like Bee Swarm's bears). Talking to one (E at the rock,
-- action RockTalk) gives its next quest, or turns in the one it gave you
-- and gives the next at once. You must be at the rock: the walk back is
-- the point. Its zone must be shielded (Shops.areas). The reply is the
-- attribute MA_RockTalk; a turn-in also pops like an order (MA_OrderDone).
function scene.rockTalk(p,payload)
 if type(payload)~='table' or type(payload.id)~='string' or #payload.id>16 or p.leaving or p.busy then return end
 if not scene.opened(p,'folk') then return end
 if (p.rockTalkAt or 0)>now then return end
 local RF=Shops.RockFolk
 local site=RF.site(Config.DigCube,Config.OreSpires.sites(Config.DigCube),payload.id)
 local hr=characterRoot(p)
 if not site or not hr then return end
 local pos=hr.Position
 if (pos.X-site.x)^2+(pos.Z-site.z)^2>(RF.REACH+8)^2 or math.abs(pos.Y-site.y)>40 then return end
 p.rockTalkAt=now+.5
 local profile=data(p)
 local levels={drones=p.droneCount or 0,depth=Shops.gearValue(profile,'depth')}
 local said,pay=RF.talk(profile,payload.id,Shops.areas(profile),Shops.Daily.base(profile),p.player.UserId,levels)
 if not said then return end
 local cash,drone=0,false
 if pay then
  cash=math.max(0,math.floor(pay.cash or 0))
  if pay.drone then
   scene.itemBodies(p) -- (the new body joins the bay's bodies, as day 7's)
   drone=Shops.Items.addBall(profile)
   -- (A full bay: its worth in cash instead, as the daily reward does.)
   if not drone then cash+=Shops.Daily.base(profile) end
  end
  local run=profile.run
  run.wallet.Quartz=math.min(2^50,run.wallet.Quartz+cash);run.credits=run.wallet.Quartz
  if pay.ore and pay.dust then Shops.addDust(profile,pay.ore,pay.dust) end
  if pay.item and scene.itemGive then for _=1,pay.count or 1 do scene.itemGive(p,pay.item,'order') end end
  if drone then
   if scene.helpers then scene.helpers:sync(p) end
   refreshStats(p)
  end
  p.publishDirty=true
 end
 p.dirty=true;p.rocksDirty=true
 scene.rockSerial=(scene.rockSerial or 0)+1
 p.player:SetAttribute('MA_RockTalk',Http:JSONEncode({id=payload.id,event=said.event,say=said.say,title=said.title,serial=scene.rockSerial,
  cash=pay and cash or nil,drone=drone or nil,item=pay and pay.item or nil,count=pay and pay.count or nil,ore=pay and pay.ore or nil,dust=pay and pay.dust or nil}))
 if pay then
  scene.orderSerial=(scene.orderSerial or 0)+1
  p.player:SetAttribute('MA_OrderDone',tostring(pay.title)..'|'..cash..'|'..scene.orderSerial)
 end
end
-- The daily reward (Shops.Daily; owner, Dec 8): today's day of the row,
-- claimed from the HUD's DAILY square anywhere, once a day. Saved through
-- transact like a purchase, so a claim is never lost or paid twice.
function scene.claimDaily(p,payload)
 if not validPayload(payload) or payload.runId~=data(p).run.id then return end
 if not scene.opened(p,'daily') then notice(p,'Not yet');return end
 scene.itemBodies(p) -- (day 7's drone joins the bay's bodies)
 transact(p,'daily:'..payload.txId,function(copy)
  local ok,result=Shops.Daily.claim(copy,os.time(),payload.txId,payload.runId)
  if ok then return result end;return nil,result
 end,function(result)
  if result.drone then
   if scene.helpers then scene.helpers:sync(p) end
   refreshStats(p)
  end
  scene.dailySerial=(scene.dailySerial or 0)+1
  p.player:SetAttribute('MA_DailyClaim',string.format('%d|%s|%d|%d|%d|%d|%d',result.day,result.kind,result.cash or 0,
   result.ore or 0,result.amount or 0,result.drone and 1 or 0,scene.dailySerial))
  local what=result.kind=='dust' and ('+'..(result.amount or 0)..' '..Shops.dustName(result.ore))
   or ((result.drone and 'A free drone · ' or '')..'+$'..(result.cash or 0))
  notice(p,'Day '..result.day..' · '..what)
  p.publishDirty=true
 end)
end
-- The Shield Shop (Shops.unlockArea): the next ore area, free with enough
-- drone cores (p.droneCount, worked out in scene.zoneStep).
function scene.unlockArea(p,payload)
 if not validPayload(payload) or payload.runId~=data(p).run.id or activeAssault(p) then return end
 if scene.introStep(p) then notice(p,'Not yet');return end
 if not atStation(p,shopStations.Areas,22) then notice(p,'Visit the Shield Shop.');return end
 local D=Config.DigCube
 -- (A refusal is told by transact.)
 transact(p,'area:'..payload.txId,function(copy)
  local ok,result=Shops.unlockArea(copy,payload.ore,p.droneCount or 0,D.RING_DRONES,payload.txId,payload.runId)
  if ok then return result end;return nil,result
 end,function(result)
  local ore=D.ORES[result.ore]
  p.rings=Shops.areas(data(p));p.player:SetAttribute('MA_Rings',p.rings)
  notice(p,(ore and (ore.ground or ore.name) or 'New')..' ground is shielded!')
  p.publishDirty=true
 end)
end
function scene.buyStarUpgrade(p,payload)
 if not validPayload(payload) or payload.runId~=data(p).run.id or activeAssault(p) then return end
 if not atStation(p,shopStations.Ruby,12) then notice(p,'Visit the Star Shop.');return end
 transact(p,'stars:'..payload.txId,function(copy)
  local ok,result=Pro.buyStarUpgrade(copy,payload.upgradeId,payload.level,payload.txId,payload.runId)
  if ok then return result end;return nil,result
 end,function(result)
  scene.syncRuntimeFleet(p)
  if result.id=='selector' and p.miningSquare and not p.miningSquare.field.cfg.WholeField then
   local width=Workshop.selectorWidth(data(p))
   -- Keep the pin object so active cuts, deliveries and press jobs stay attached.
   p.miningSquare.half=width*.5
   scene.publishSquareStatus(p)
   p.player:SetAttribute('MA_SelectorWidth',width)
  end
  scene.applyWalkSpeed(p);notice(p,result.title..' · '..result.level..'×');p.publishDirty=true
 end)
end
function scene.moveSquareWork(p,current,square)
 if not current then return end
 -- A new destination can redirect an unfinished flight from the depot.
 for _,d in ipairs(p.drones) do
  if d.chargedPin==current then d.chargedPin=square end
 end
 local sameField=current.field==square.field
 local press=p.compactor
 if press and press.pressJob and not press.pressJob.startedAt then scene.resetPress(press,true) end
 if not sameField then return end
 local function staysInSquare(r)
  return r and not r.paid and r.part.Parent
   and scene.rockInSquare(square,r)
 end
 for _,r in ipairs(square.field.resources) do
  if r.lastPin==current and r.lastPinOwner==p.player.UserId and staysInSquare(r) then r.lastPin=square end
 end

end
-- Walking onto a square field puts the crew to work there; no click needed.
-- After a recall, the same field waits until the player leaves and returns.
function scene.autoField(p)
 if not scene.flatFields or now<(p.autoFieldAt or 0) or not healthy(p) then return end
 p.autoFieldAt=now+.4
 local hr=characterRoot(p);if not hr then return end
 local inside
 for _,field in ipairs(patches) do
  if field.cfg.WholeField and field.cfg.SelectionOnly then
   local point=field.part.CFrame:PointToObjectSpace(hr.Position)
   if math.abs(point.X)<=field.part.Size.X*.5 and math.abs(point.Z)<=field.part.Size.Z*.5 and point.Y>-2 and point.Y<12 then inside=field;break end
  end
 end
 if not inside then p.autoFieldSeen=nil;return end
 if p.autoFieldSeen==inside then return end
 p.autoFieldSeen=inside
 if p.miningSquare and p.miningSquare.field==inside then return end
 if activeAssault(p) or not playerCanMine(p,inside) then return end
 scene.placeSquare(p,{runId=data(p).run.id,fieldId=inside.id,position=inside.part.Position+Vector3.yAxis*inside.part.Size.Y*.5})
end
function scene.placeSquare(p,payload)
 if type(payload)~='table' or payload.runId~=data(p).run.id or not R.finite(payload.fieldId) or typeof(payload.position)~='Vector3' then
  commandReply(p.player,payload,'rejected','Field selection is unavailable.');return
 end
 local field=scene.patchById[payload.fieldId]
 if not field or not field.cfg.SelectionOnly then
  commandReply(p.player,payload,'rejected','Select a spot on the mining bed.');return
 end
 if activeAssault(p) then
  commandReply(p.player,payload,'rejected','Recall fighting drones before selecting an area.');return
 end
 local position=payload.position
 if not R.finite(position.X) or not R.finite(position.Z) then return end
 local part=field.part
 local center,fieldWidth=Mining.fieldSelection(position,part)
 if not center then commandReply(p.player,payload,'rejected','Select a spot on the mining bed.');return end
 local hr=characterRoot(p)
 local square={field=field,center=center,half=(fieldWidth or Workshop.selectorWidth(data(p)))*.5,placedAt=now}
 if not hr or not scene.squareInRange(hr.Position,square) then
  commandReply(p.player,payload,'rejected','Move closer to select that area.');return
 end
 local leadId=not fieldWidth and payload.leadId or nil
 local lead=type(leadId)=='string' and #leadId<=128 and resources[leadId]
 if lead and not lead.openReady and not lead.paid and not lead.cargoProduced and lead.hp>0 and lead.part.Parent and now>=lead.readyAt
  and scene.rockInSquare(square,lead) then
  if not next(lead.slots) then square.leadId=leadId;square.focusId=leadId
  else
   for id in pairs(lead.slots) do
    local worker=drones[id]
    if worker and worker.owner==p.player.UserId and worker.target==lead then square.focusId=leadId;break end
   end
  end
 end
 local current=p.miningSquare
 local samePin=current and current.field==field and current.half==square.half and (current.center-center).Magnitude==0
 if samePin and leadId~=nil and not square.focusId then
  commandReply(p.player,payload,'accepted');return
 end
 -- This is a command to the fleet within a validated bed and walking range.
 -- Mining itself still checks the worker's contact path and target ownership.
 if samePin then
  current.directId=nil -- Confirming the plot restores automatic crew assignment.
  current.leadId=square.leadId;current.focusId=square.focusId
  scene.publishSquareFocus(p,current)
  commandReply(p.player,payload,'accepted');return
 end
 scene.moveSquareWork(p,current,square)
 for _,d in ipairs(p.drones) do
  if d.hp<=0 or d.carrierId then continue end
  if current and d.squareJob==current and d.target and not d.target.paid and scene.rockInSquare(square,d.target) then
   d.squareJob=square
   continue
  end
  d.thinkPosition=d.pos;d.thinkUntil=now+seed:NextInteger(8,26)*.01
  if DroneRoles.isWorker(d.role) then
   if d.target or d.lingerUntil or d.breaker then scene.releaseSquareApproach(d) end
   d.field=nil;d.autoField=nil;d.squareSearchAt=nil
  elseif d.role=='Compactor' then
   d.pressSearchAt=nil
  elseif d.role=='Courier' and d.orePickupId and not d.oreDock then
   local drop=pickups[d.orePickupId]
   if drop and drop.courier==d then drop.courier=nil end
   d.orePickupId=nil
  end
 end
 p.previousSquare=p.previousSquare or current
 p.oreQueue={};p.workField=field.id;p.miningSquare=square
 scene.publishSquareStatus(p)
 p.player:SetAttribute('MA_SelectorField',field.id)
 p.player:SetAttribute('MA_SelectorWidth',square.half*2)
 p.player:SetAttribute('MA_Selector',center)
 commandReply(p.player,payload,'accepted')
end
-- Ready rewards are claimed by the mining owner/run. No remote supplies damage or payout.
function scene.releaseOpenWorkers(r)
 local workers={};for id in pairs(r.slots) do workers[#workers+1]=drones[id] end
 for _,worker in ipairs(workers) do if worker and worker.target==r then release(worker);worker.squareSearchAt=nil end end
end
-- Crew abilities: rock breaks fill one button per drone type; a full button fires.
do
 local fx=Instance.new('RemoteEvent');fx.Name='CrewFX';fx.Parent=net
 scene.crewFX=fx
end
function scene.crewRoles(p)
 local roles={}
 for _,d in ipairs(p.drones) do if DroneRoles.isWorker(d.role) then table.insert(roles,d.role) end end
 return roles
end
function scene.crewBreak(owner)
 local p=profiles[owner];if not p or not p.crew then return end
 CrewAbilities.onBreak(p.crew,scene.crewRoles(p))
end
function scene.crewRockOpen(p,r,square)
 if r.paid or r.hp<=0 or r.openReady or r.openingAt or r.kind=='Geode' or not r.part.Parent or now<r.readyAt then return false end
 if square and not scene.rockInSquare(square,r) then return false end
 for id in pairs(r.slots) do local worker=drones[id];if not worker or worker.owner~=p.player.UserId then return false end end
 return true
end
-- The crew buttons in the dig field (owner, Nov 23: the player just stood
-- around; the buttons charged from dig breaks but could never be fired
-- there). Barrage: every drone of that type takes a huge bite out of the
-- piece it is cutting, one after another (it finishes soft rock outright;
-- on hard rock it is DigCube.STRIKE.bite of the piece, so it is worth saving
-- for deep rock and ore). Shockwave: the rock around the spot the crew is
-- digging at (your tapped spot, else you) breaks in one blast, ore first.
-- (Numbers in DigCube.STRIKE: this script is at Luau's 200-local limit.)
-- The open, unclaimed cell nearest a point (to its edge), in a loaded chunk.
function scene.crewDigSeed(point)
 local DigCube=Config.DigCube
 local F=scene.digField
 local best,bestDig,score=nil,nil,math.huge
 for _,c in ipairs(DigCube.chunksNear(point.X,point.Z,DigCube.STRIKE.reach+DigCube.MINE_RADIUS)) do
  local ch=F.chunks[DigCube.chunkKey(c[1],c[2])]
  if ch and ch.ready and not scene.digBlocked(c[1],c[2]) then
   local cube=ch.cube
   local taken={}
   for id in pairs(ch.claimed) do taken[id]=true end
   for id in pairs(cube.frontier) do
    local cell=cube.cells[id]
    local s=math.max(0,math.sqrt((ch.origin.X+cell.cx-point.X)^2+(ch.origin.Z+cell.cz-point.Z)^2)-cell.radius)
    if s<score and s<=DigCube.STRIKE.reach and not taken[id] and DigCube.diggable(cube,id,taken) then best,bestDig,score=id,ch,s end
   end
  end
 end
 return best,bestDig
end
function scene.crewAbilityDig(p,payload)
 local DigCube=Config.DigCube
 local hr=characterRoot(p)
 if not hr or p.busy or not healthy(p) then return end
 local role=CrewAbilities.role(payload.role)
 local entry=CrewAbilities.ROLES[role];if not entry then return end
 local F=scene.digField
 local shooters,power={},0
 for _,d in ipairs(p.drones) do
  if CrewAbilities.role(d.role)==role and d.hp>0 then
   power+=(d.stats.miningDPS or 0)*DigCube.power(DigCube.style(d.role))
   table.insert(shooters,d)
  end
 end
 if #shooters==0 then return end
 local owner=p.player.UserId
 local color=Color3.fromRGB(table.unpack(entry.color))
 p.crewHits=p.crewHits or {}
 if entry.kind=='Barrage' then
  local cutting={}
  for _,d in ipairs(shooters) do
   local job=d.digJob
   if job and not job.broken and job.contact and (job.ch or scene.dig).generation==job.generation then table.insert(cutting,d) end
  end
  if #cutting==0 then notice(p,'Your drones are not cutting anything yet.');return end
  local ok,message,kind=CrewAbilities.trigger(p.crew,role,scene.crewRoles(p),now)
  if not ok then notice(p,tostring(message));return end
  local shots={}
  for i,d in ipairs(cutting) do
   local at=now+kind.lead+(i-1)*kind.stagger
   table.insert(p.crewHits,{at=at,dig='Barrage',drone=d,job=d.digJob,seconds=kind.shotSeconds})
   table.insert(shots,{drone=d.id,position=d.digJob.contact,at=at})
  end
  scene.crewFX:FireAllClients({kind='Barrage',role=role,name=entry.name,owner=owner,color=color,shots=shots,at=now})
 else
  -- The seed: the open cell nearest the crew's focus, in a loaded chunk.
  local point=hr.Position
  local tapped=p.digFocus and now<(p.digFocusUntil or 0) and p.digFocus
  if tapped and Vector3.new(tapped.X-point.X,0,tapped.Z-point.Z).Magnitude<=DigCube.MINE_RADIUS then point=tapped end
  local plot=p.digPlot
  if plot and (point.X<plot.x0 or point.X>plot.x1 or point.Z<plot.z0 or point.Z>plot.z1) then point=Vector3.new(plot.cx,point.Y,plot.cz) end
  local best,bestDig=scene.crewDigSeed(point)
  if not best then notice(p,'No rock here to blast.');return end
  local ok,message,kind=CrewAbilities.trigger(p.crew,role,scene.crewRoles(p),now)
  if not ok then notice(p,tostring(message));return end
  local cell=bestDig.cube.cells[best]
  local center=bestDig.origin+Vector3.new(cell.cx,cell.y1,cell.cz)
  table.insert(p.crewHits,{at=now+kind.impact,dig='Shockwave',drone=shooters[1],point=center,budget=power*DigCube.STRIKE.seconds})
  scene.crewFX:FireAllClients({kind='Shockwave',role=role,name=entry.name,owner=owner,color=color,position=center,radius=DigCube.STRIKE.radius*.8,at=now,impact=kind.impact})
 end
 p.lastCrewJSON=nil
 commandReply(p.player,payload,'accepted')
end
function scene.crewDigHit(p,hit)
 local DigCube=Config.DigCube
 local d=hit.drone
 if not healthy(p) or not d or d.hp<=0 or d.owner~=p.player.UserId then return end
 if hit.dig=='Barrage' then
  local job=hit.job
  local dig=job.ch or scene.dig
  if d.digJob~=job or job.broken or dig.generation~=job.generation then return end
  local bite=math.max((d.stats.miningDPS or 0)*DigCube.power(job.style)*hit.seconds,job.maxHp*DigCube.STRIKE.bite)
  job.hp-=bite
  d.digProgress=math.clamp(1-job.hp/job.maxHp,0,1);d.digDirty=true
  scene.digChips(job,d,p)
  if job.hp<=0 then
   scene.digBreak(job,d,p)
   if job.queue then scene.digNextLine(d,p,job) end
  end
 else
  -- Chosen again at impact: a drone may have taken the first cell meanwhile.
  local seed,dig=scene.crewDigSeed(hit.point)
  if not seed then return end
  local cube=dig.cube
  local taken={}
  for id in pairs(dig.claimed) do taken[id]=true end
  local style=DigCube.style(d.role)
  local ids=DigCube.cluster(cube,seed,{radius=DigCube.STRIKE.radius,maxCells=DigCube.STRIKE.maxCells,budget=hit.budget,taken=taken,preferOre=true,
   mul=function(id) return scene.digHpMul(id,dig) end})
  if not dig.rendered then scene.digRender(dig) end
  local _,cx,cz=DigCube.chunkArea(cube,ids)
  local volume=DigCube.volume(cube,ids)
  scene.digBreak({ch=dig,generation=dig.generation,ids=ids,left=table.clone(ids),key=DigCube.key(ids),code=style.code,style=style,kernel=style.kernel,
   cx=cx,cz=cz,hp=0,maxHp=1,volume=volume,volFrac=0,rock=DigCube.rockDrops(volume),rockPaid=0,nodes={}},d,p)
 end
end
function scene.crewAbility(p,payload)
 if type(payload)~='table' or type(payload.role)~='string' or #payload.role>24 or payload.runId~=data(p).run.id then return end
 if p.digging and scene.digField then scene.crewAbilityDig(p,payload);return end
 local square=p.miningSquare
 local hr=characterRoot(p)
 if not square or not hr or activeAssault(p) or p.busy then notice(p,'Walk onto a field first.');return end
 local role=CrewAbilities.role(payload.role)
 local entry=CrewAbilities.ROLES[role];if not entry then return end
 local center
 if entry.kind=='Shockwave' then
  local focus=square.focusId and resources[square.focusId]
  if focus and scene.crewRockOpen(p,focus,square) then center=focus.position end
  if not center then
   local best=math.huge
   for _,r in ipairs(square.field.resources) do
    if scene.crewRockOpen(p,r,square) then
     local distance=(r.position-hr.Position).Magnitude
     if distance<best then best=distance;center=r.position end
    end
   end
  end
  if not center then notice(p,'No rocks here to blast.');return end
 end
 if entry.kind=='Barrage' then
  local any=false
  for _,r in ipairs(square.field.resources) do if scene.crewRockOpen(p,r,square) then any=true;break end end
  if not any then notice(p,'No rocks here to blast.');return end
 end
 local ok,_,kind=CrewAbilities.trigger(p.crew,role,scene.crewRoles(p),now)
 if not ok then notice(p,tostring(_));return end
 local color=Color3.fromRGB(table.unpack(entry.color))
 local owner=p.player.UserId
 local open={}
 for _,r in ipairs(square.field.resources) do if scene.crewRockOpen(p,r,square) then table.insert(open,r) end end
 local power=0
 local shooters={}
 for _,d in ipairs(p.drones) do
  if CrewAbilities.role(d.role)==role and d.hp>0 then
   power+=d.stats.miningDPS or 0
   table.insert(shooters,{id=d.id,position=d.pos,power=d.stats.miningDPS or 0})
  end
 end
 p.crewHits=p.crewHits or {}
 if entry.kind=='Barrage' then
  -- Every drone of this type fires one big shot at its own rock, in turn.
  local shots={}
  for i,pair in ipairs(CrewAbilities.barragePairs(open,shooters)) do
   local at=now+kind.lead+(i-1)*kind.stagger
   local shotPower=pair.shooter.power
   table.insert(p.crewHits,{at=at,rock=pair.rock,kind='Barrage',damage=function(r) return CrewAbilities.shotDamage(shotPower,r.hp) end})
   table.insert(shots,{drone=pair.shooter.id,position=pair.rock.position,at=at})
  end
  scene.crewFX:FireAllClients({kind='Barrage',role=role,name=entry.name,owner=owner,color=color,shots=shots,at=now})
 else
  local targets=CrewAbilities.shockTargets(open,center,kind.radius)
  scene.crewFX:FireAllClients({kind='Shockwave',role=role,name=entry.name,owner=owner,color=color,position=center,radius=kind.radius,at=now,impact=kind.impact})
  for _,r in ipairs(targets) do
   table.insert(p.crewHits,{at=now+kind.impact,rock=r,kind='Shockwave',damage=function(rock) return CrewAbilities.shockDamage(power,rock.hp,rock.maxHP) end})
  end
 end
 p.lastCrewJSON=nil
 commandReply(p.player,payload,'accepted')
end
function scene.crewStep(p)
 local hits=p.crewHits
 if not hits or #hits==0 then return end
 local owner=p.player.UserId
 local index=1
 while index<=#hits do
  local hit=hits[index]
  if now<hit.at then index+=1;continue end
  table.remove(hits,index)
  if hit.dig then scene.crewDigHit(p,hit);continue end
  local r=hit.rock
  if healthy(p) and scene.crewRockOpen(p,r,nil) then
   local amount=hit.damage(r)
   if amount>0 then
    local origin=r.position+Vector3.yAxis*7
    local actor={id=tostring(owner)..':crew-ability',owner=owner,hp=1,life=1,role='Striker',pos=origin,
     owned={type='Blue'},stats={yieldMultiplier=1,geodeMultiplier=1,miningDPS=0}}
    hitResource(actor,r,amount,false,nil,origin,'FieldTool',{consumable=true,toolKind=hit.kind,point=r.position})
   end
  end
 end
end
function scene.focusResource(p,payload)
 if type(payload)~='table' or payload.runId~=data(p).run.id then return end
 local square=p.miningSquare
 local r=type(payload.resourceId)=='string' and resources[payload.resourceId]
 local hr=characterRoot(p)
 if not square or not r or r.paid or r.openReady or r.openingAt or now<r.readyAt or not r.part.Parent
  or not hr or not scene.squareInRange(hr.Position,square) or not scene.rockInSquare(square,r) or not playerCanMine(p,r.field) then
  commandReply(p.player,payload,'rejected','Select a nearby area containing an available rock.');return
 end
 for id in pairs(r.slots) do if drones[id] and drones[id].owner~=p.player.UserId then
  commandReply(p.player,payload,'rejected','Another crew is mining that rock.');return
 end end
 local newAttempt=square.directId~=r.id or r.geodeRejectedOwner==p.player.UserId
 if r.geodeRejectedOwner==p.player.UserId then r.geodeRejectedOwner=nil end
 if newAttempt and r.kind=='Geode' and not r.geodePassed then
  -- Bound assembly time; repeated clicks cannot postpone the power check.
  r.geodeRallyUntil=now+Mining.GEODE_RALLY_TIME
  if r.geodeTestAt then r.geodeTestAt=r.geodeRallyUntil;r.geodeTestDamage=0 end
 end
 square.directId=r.id;square.focusId=r.id
 for _,d in ipairs(p.drones) do
  if DroneRoles.isWorker(d.role) and not d.carrierId and d.target~=r then
   release(d);d.field=nil;d.autoField=nil;d.squareSearchAt=nil;d.thinkPosition=d.pos;d.thinkUntil=now+.045*(d.slot%5)
  end
 end
 scene.publishSquareFocus(p,square)
 commandReply(p.player,payload,'accepted')
end
-- A sealed discovery has its own identity and never occupies a mining/respawn slot.
function scene.leaveGeode(d,rock,specialist)
 local p=profiles[d.owner];if not healthy(p) then return end
 local bed=rock.field.part
 local localPoint=bed.CFrame:PointToObjectSpace(rock.position)+Vector3.new(3.5,0,3.5)
 localPoint=Vector3.new(math.clamp(localPoint.X,-bed.Size.X*.5+1.5,bed.Size.X*.5-1.5),0,
  math.clamp(localPoint.Z,-bed.Size.Z*.5+1.5,bed.Size.Z*.5-1.5))
 local r=makeResource(rock.field,bed.CFrame:PointToWorldSpace(localPoint),'Crystal',11,rock.ore,1.8,3,nil,nil,{cut=rock.part:GetAttribute('CrystalCut') or 'Original'})
 r.kind='Geode';r.referenceCrystal=false;r.part:SetAttribute('Kind','Geode');r.part:SetAttribute('ReferenceCrystal',false)
 r.sealedDrop=true;r.gemReward=true;r.openReady=true;r.openOwner=d.owner;r.openRun=data(p).run.id
 r.openActor={owner=d.owner,role=d.role,stats=Pro.clone(d.stats)};r.openSpecialist=specialist
 r.readyAt=now+.75;r.spawnAt=now-2;r.hp=1;r.consumableWorked=rock.consumableWorked
 -- Roll once on the server; do not replicate the contents before opening.
 local tierIndex,tier=Mining.rollGeodeTier(math.random())
 r.geodeTier=tierIndex;r.rewardCount=tier.gems
 r.modifiers=bit32.bor(rock.modifiers or 0,tier.modifiers)
 r.part.Color=Color3.fromRGB(76,67,58);r.part.Material=Enum.Material.Slate
 r.part:SetAttribute('SealedDrop',true);r.part:SetAttribute('OpenReady',true)
 r.part:SetAttribute('TierHint',math.max(1,(r.geodeTier or 1)-1))
 r.part:SetAttribute('OpenOwner',d.owner);r.part:SetAttribute('OpenReadyAt',now)
 r.part:SetAttribute('SpawnAt',r.spawnAt);r.part:SetAttribute('ReadyAt',r.readyAt)
 r.part:SetAttribute('DropFrom',rock.part.Position);r.part:SetAttribute('DropAt',now);r.part:SetAttribute('DropLandsAt',r.readyAt)
 r.part:SetAttribute('HP',1);r.part:SetAttribute('CrackProgress',0)
 return r
end
function scene.openResource(p,payload)
 if type(payload)~='table' or payload.runId~=data(p).run.id then return end
 local r=type(payload.resourceId)=='string' and resources[payload.resourceId]
 local hr=characterRoot(p)
 if not r or not r.openReady or r.openingAt or r.paid or now<r.readyAt or not r.part.Parent or not hr
  or r.openOwner~=p.player.UserId or r.openRun~=data(p).run.id or not playerCanMine(p,r.field)
  or (hr.Position-r.position).Magnitude>Mining.OPEN_REACH or not abilityLineOfSight(p,hr.Position,r) then return end
 scene.startStrike(r)
end
-- One order: the owner's crew charges a combined strike, then the shell bursts.
function scene.startStrike(r)
 if r.sealedDrop then
  r.openingAt=now+Mining.STRIKE_CHARGE
  r.part:SetAttribute('StrikeAt',now)
 else
  r.openingAt=now+(r.kind=='Geode' and .85 or .24)
 end
 r.part:SetAttribute('OpeningAt',r.openingAt)
 r.part:SetAttribute('OpenReady',false)
end
function scene.stepGeode(r)
 if r.paid then return end
 if r.openReady then
  local p=profiles[r.openOwner]
  if not p or p.leaving or data(p).run.id~=r.openRun then
   -- Retire abandoned discoveries; their original rocks already replenished.
   r.paid=true;r.removeAt=now;r.part.CanQuery=false;r.part.CanCollide=false
   return
  end
  if not r.openingAt and r.sealedDrop and now>=r.readyAt and healthy(p) then
   local hr=characterRoot(p)
   if hr and (hr.Position-r.position).Magnitude<=Mining.STRIKE_PROXIMITY and playerCanMine(p,r.field) then
    scene.startStrike(r);r.part:SetAttribute('OpenReady',false)
   end
  end
  if r.openingAt and now>=r.openingAt and healthy(p) then
   r.paid=true;r.hp=0;r.manualOpened=true;r.removeAt=now+3
   r.splitAt=now
   r.part:SetAttribute('HP',0);r.part:SetAttribute('CrystalSplitAt',now);r.part:SetAttribute('CrystalBreakAt',now)
   r.part:SetAttribute('CrystalBreakOwner',r.openOwner);r.part:SetAttribute('BreakSerial',1)
   if r.geodeTier then r.part:SetAttribute('GeodeTier',r.geodeTier);r.part:SetAttribute('GeodeGems',r.rewardCount or 1) end
   r.part.CanQuery=false;r.part.CanCollide=false;r.part.CanTouch=false
   local count=r.rewardCount or 1
   for _=1,count do r.cargoProduced=nil;award(r.openActor,r,r.openSpecialist,false) end
   -- Discovery credit and the field vacancy belong to the original completed rock.

  end
  return
 end

end
local function commandPlayer(pl: any,action: any,payload: any)
 local p=profiles[pl.UserId];if not p or p.player~=pl then commandReply(pl,payload,'rejected','Fleet unavailable');if action=='ChooseCard' then offerReply(pl,payload,'rejected','Fleet unavailable') end;return end
 -- The vacuum reports several times a second; it has its own way in, never
 -- turned away by the command budget below or a busy fleet (owner, Nov 26:
 -- "stop being so STRICT with the server checking").
 -- (Its only limit: 30 a second, far over what the vacuum sends. Each call
 -- walks the server's rubble list, so an unbounded stream was a way to stall
 -- the server.)
 if action=='CollectRubble' then
  local t=os.clock()
  if t-(p.rubbleAt or 0)<1/30 then return end
  p.rubbleAt=t
  scene.digCollectRubble(p,payload);return
 end
 -- A landing that flops you (owner, Dec 9: ragdoll now and then;
 -- Shops.Playthings.ragdoll). The client picks the moment; at most one each
 -- Playthings.FLOP.GAP seconds.
 if action=='Flop' then
  local t=os.clock()
  local ch=p.player.Character
  if ch and characterRoot(p) and t-(p.flopAt or 0)>=Shops.Playthings.FLOP.GAP-1 then
   p.flopAt=t
   pcall(Shops.Playthings.ragdoll,ch,Shops.Playthings.FLOP.FOR)
  end
  return
 end
 -- The geode rope's press and release, never turned away either (a lost
 -- release would leave you pulling).
 if action=='GeodeRope' or action=='GeodeGame' then if characterRoot(p) then scene.geodeCommand(p,action,payload) end;return end
 if action=='ChooseCard' then
  local committed,conflict=committedOffer(p,payload)
  if committed then offerReply(pl,payload,'accepted','Card installed');return end
  if conflict then offerReply(pl,payload,'rejected','This install was already used');return end
 end
 local duration=math.max(0,now-p.bucketAt);p.tokens=math.min(7,p.tokens+duration*3);p.bucketAt=now
 if p.tokens<1 then if now>=(p.nextCommandRejection or 0) then p.nextCommandRejection=now+.35;commandReply(pl,payload,'rejected','Too many commands');if action=='ChooseCard' then offerUnavailable(p,pl,payload,'Too many commands') end end;return end;p.tokens=p.tokens-1
 if type(action)~='string' or #action>24 or not healthy(p) or not characterRoot(p) then commandReply(pl,payload,'rejected','Fleet unavailable');if action=='ChooseCard' then offerUnavailable(p,pl,payload,'Fleet unavailable') end;return end
 if p.miningSquare and (action=='MineOre' or action=='Patch' or action=='AssignSlot' or action=='CancelDrone') then
  local reason='Recall your fleet before giving it a different kind of order.'
  notice(p,reason);commandReply(pl,payload,'rejected',reason);return
 end
 if action=='BuyDrone' then
  local kind=type(payload)=='table' and payload.droneType or payload
  if type(kind)~='string' or not DroneCatalog.Types[kind] then return end
  if not atHome(p) or activeAssault(p) then notice(p,'Visit the depot to buy a permanent miner.');return end
  if type(payload)=='table' and (not validPayload(payload) or payload.runId~=data(p).run.id) then return end
  local txId=type(payload)=='table' and payload.txId or Http:GenerateGUID(false)
  local runId=data(p).run.id
  transact(p,'drone:'..txId,function(copy)
   local ok,result=Pro.buyDrone(copy,kind,txId,runId,{atDepot=true,activeEncounter=false})
   if ok then return result end;return nil,result
  end,function(result)
   local owned
   for _,entry in ipairs(data(p).fleet) do if entry.id==result.droneId then owned=entry;break end end
   if owned and not drones[owned.id] then
    if p.testFleet then table.insert(p.testFleet,Pro.clone(owned)) end
    spawnDrone(p,owned,#p.drones+1)
   end
   logistics:refresh(p);notice(p,DroneCatalog.Types[kind].Name..' added to your permanent fleet.');p.publishDirty=true
  end)
 elseif action=='BuyCarrier' or action=='BuyBackpack' or action=='LoadCarrier' or action=='CarrierPatch' or action=='RecallCarrier' or action=='Deposit' or action=='LaunchStorage' or action=='AutoLaunch' then
  logistics:command(p,action,payload)
 elseif action=='MiningAbility' then
  miningAbility(p,payload)
 elseif action=='UseItem' then
  scene.itemUse(p,payload)
 elseif action=='BayMove' then
  scene.itemBayMove(p,payload)
 elseif action=='Lab' then
  scene.labCommand(p,payload)
 elseif action=='PlaceConsumable' then
  if consumableService then consumableService:command(p,payload) end
 elseif action=='EquipFieldTool' or action=='UseFieldTool' then
  if scene.fieldTools then scene.fieldTools:command(p,action,payload) end
 elseif action=='BuyUpgrade' then
  buyShopUpgrade(p,pl,payload)
 elseif action=='BuyStarUpgrade' then
  scene.buyStarUpgrade(p,payload)
 elseif action=='BuyGear' then
  scene.buyGear(p,payload)
 elseif action=='ClaimOrder' then
  scene.orderClaim(p,payload)
 elseif action=='RockTalk' then
  scene.rockTalk(p,payload)
 elseif action=='BuyStock' then
  scene.buyStock(p,payload)
 elseif action=='IntroBeat' then
  scene.introBeat(p,payload)
 elseif action=='BuyDecor' then
  scene.buyDecor(p,payload)
 elseif action=='RobuxBuy' then
  scene.robuxAsk(p,payload)
 elseif action=='PlaceDecor' then
  scene.placeDecor(p,payload)
 elseif action=='PickDecor' then
  scene.pickDecor(p,payload)
 elseif action=='UnlockArea' then
  scene.unlockArea(p,payload)
 elseif action=='ClaimDaily' then
  scene.claimDaily(p,payload)
 elseif action=='PlaceSelector' then
  scene.placeSquare(p,payload)
 elseif action=='FocusResource' then
  scene.focusResource(p,payload)
 elseif action=='CrewAbility' then
  scene.crewAbility(p,payload)
 elseif action=='DigOpen' then
  scene.digRequestOpen(p,payload)
 elseif action=='DigPlot' then
  scene.digMarkPlot(p,payload)
 elseif action=='DigShovel' then
  scene.digShovel(p,payload)
 elseif action=='Tutorial' then
  scene.tutorialToggle(p)
 elseif action=='DefaultLoadout' then
  scene.defaultLoadout(p)
 elseif action=='ShovelPickup' then
  scene.digShovelPickup(p)
 elseif action=='CollectRubble' then
  scene.digCollectRubble(p,payload)
 elseif action=='VacuumGem' then
  scene.vacuumGem(p,payload)
 elseif action=='TowGems' then
  scene.towGems(p,payload)
 elseif action=='Vacuum' then
  -- The rock vacuum (DigVacuum) is drawn for everyone while it runs. What it
  -- picks up still goes through CollectRubble.
  local on=type(payload)=='table' and payload.on==true and p.digging==true
  p.player:SetAttribute('Vacuuming',on or nil)
  p.vacuuming=on or nil
 elseif action=='DigFocus' then
  local point=type(payload)=='table' and payload.point
  if typeof(point)=='Vector3' and scene.digInside(point,2) then
   p.digFocus=point;p.digFocusUntil=now+15
   for _,d in ipairs(p.drones) do scene.digDrop(d);d.digPickAt=0 end
  end
 elseif action=='OpenResource' then
  scene.openResource(p,payload)
 elseif action=='PickupOre' then
  scene.requestOrePickup(p,payload)
 elseif action=='DevMeteor' then
  -- Studio only: bring one down near you now (payload.kind 1..3, else picked).
  if not RunService:IsStudio() then return end
  local k=type(payload)=='table' and math.floor(tonumber(payload.kind) or 0) or 0
  scene.meteorSpawn(Shops.Meteors.KINDS[k] and k or nil,p)
 elseif action=='DevFillBag' then
  if not RunService:IsStudio() then return end
  local field=p.workField and scene.patchById[p.workField] or patches[1]
  local material=field.cfg.Material or field.cfg.Key or 'Quartz'
  local added=Pro.addCargo(data(p),material,math.max(0,Ca.capacity(data(p),previewPerks(p))-Pro.cargoUnits(data(p))),Ca.capacity(data(p),previewPerks(p)))
  if added>0 then p.dirty=true;p.publishDirty=true end
 elseif action=='DevAddDrone' then
  if not RunService:IsStudio() or type(payload)~='table' or type(payload.role)~='string' then return end
  local role=RoleConfig.StudioRoles[payload.role]
  if not role or #p.drones>=24 then return end
  p.testFleet=p.testFleet or Pro.clone(data(p).fleet)
  p.testRoll=(p.testRoll or 0)+1
  local owned={id=string.format('test:%d:add:%d',pl.UserId,p.testRoll),type=payload.role,role=payload.role,name=RoleConfig.Types[payload.role].DisplayName,flightHeight=role.height,base=Pro.clone(role.base)}
  table.insert(p.testFleet,owned)
  local d=spawnDrone(p,owned,#p.drones+1);snapshotDrone(d)
  pl:SetAttribute('MA_TestLoadoutLabel',tostring(#p.testFleet)..' preview drones')
  refreshStats(p);p.publishDirty=true
 elseif action=='NormalLoadout' then
  if not preview then return end
  leaveField(p);RoleEffects.ClearAbility(pl.UserId);p.ability=nil;p.testFleet=nil;rebuildFleet(p);logistics:refresh(p)
  notice(p,'Using your usual crew.');p.publishDirty=true
 elseif action=='TestLoadout' or action=='RoleLoadout' then
  if not preview or now<(p.nextTestLoadout or 0) then return end
  p.nextTestLoadout=now+RoleConfig.Settings.RandomizeCooldown;pl:SetAttribute('MA_TestReadyAt',p.nextTestLoadout)
  leaveField(p)
  for _,carrier in ipairs(data(p).logistics.carriers) do logistics:command(p,'RecallCarrier',carrier.id) end
  RoleEffects.ClearAbility(pl.UserId);p.ability=nil
  -- Preview only: {dig=true,crew={'Charger','Needler',...}} picks the dig crew
  -- (up to five known dig roles besides the Striker) for side-by-side checks.
  local digCrew: any=type(payload)=='table' and payload.dig==true
  if digCrew and type(payload.crew)=='table' then
   local named={}
   for _,name in ipairs(payload.crew) do if type(name)=='string' and Config.DigCube.STYLES[name] and RoleConfig.StudioRoles[name] and #named<5 then table.insert(named,name) end end
   if #named>0 then digCrew=named end
  end
  p.testFleet=action=='RoleLoadout' and roleTestFleet(p,nil,digCrew) or randomTestFleet(p);rebuildFleet(p);logistics:refresh(p)
  notice(p,action=='RoleLoadout' and (type(payload)=='table' and payload.dig==true and ('New dig crew: '..(p.digCrewNames or '?')..'. Press T again to reroll.') or 'All drone types ready. Click a rock to start mining.') or 'Random test loadout ready — no saved fleet changed.')
 elseif action=='Recall' then
  leaveField(p)
  for _,carrier in ipairs(data(p).logistics.carriers) do logistics:command(p,'RecallCarrier',carrier.id) end
  scene.recallCue(p,false)
  notice(p,'Orders cleared. Your backpack stays with you.');commandReply(pl,payload,'recalled','Orders cleared')
 elseif action=='Evade' then
  if now<(p.nextEvade or 0) then return end;p.nextEvade=now+2
  for _,d in ipairs(p.drones) do if d.field and R.participates(scene.patchById[d.field].e,d,data(p).run.id) then d.evade=d.evade+1 end end
 elseif action=='CancelDrone' or action=='AssignSlot' then
  local function reject(why,field,d,r) commandReply(pl,payload,'rejected',why,field,d,r) end
  if not validDroneIntent(payload) then reject('Invalid request');return end
  if payload.runId~=data(p).run.id then reject('Run changed');return end
  local d=drones[payload.droneId]
  if not d or d.owner~=pl.UserId then reject('Drone unavailable');return end
  if d.carrierId then reject('Select its carrier to give orders',nil,d);return end
  if d.life~=payload.life or d.hp<=0 or not R.allowed(d.owner,pl.UserId,d.state) then reject('Drone reprinted or unavailable',nil,d);return end
  if action=='CancelDrone' then
   local old=d.field;release(d);spend(d);d.field=nil;d.autoField=nil;d.state='Return';scene.markRecall(d);dropFieldIfEmpty(p,old)
   commandReply(pl,payload,'accepted','Drone recalled',scene.patchById[old],d);return
  end
  if not R.finite(payload.fieldId) or payload.fieldId%1~=0 or type(payload.resourceId)~='string' or #payload.resourceId>160 then reject('Invalid request',nil,d);return end
  local field=scene.patchById[payload.fieldId];local r=resources[payload.resourceId]
  if field and field.cfg.SelectionOnly then reject('Place the mining square to select crystals',field,d);return end
  if not field or (characterRoot(p).Position-field.center).Magnitude>(C.CommandRadius or 90) then reject('Too far from field',field,d);return end
  if not playerCanMine(p,field) or activeAssault(p) then reject('Clear guards first',field,d);return end
  if not nearMiningField(characterRoot(p).Position,field) then reject('Move closer to the mining area',field,d);return end
  if field.cfg.Turrets>0 and field.e.phase=='Cleared' then grantClear(p,field) end
  if not DroneRoles.isWorker(d.role) then reject('Choose the miner or breaker',field,d);return end
  if not r or r.field~=field or not r.part.Parent or r.paid or r.hp<=0 then reject('Rock unavailable',field,d);return end
  if now<r.readyAt then reject('Rock is still settling',field,d,r);return end
  if not sameRockType(d,r) then reject('This rock is already assigned to another drone type or crew',field,d,r);return end
  if d.target==r and d.field==field.id and r.slots[d.id] then commandReply(pl,payload,'accepted','Already assigned',field,d,r,r.slots[d.id]);return end
  local occupied={};for _,v in pairs(r.slots) do occupied[v]=true end
  local slot=1;while slot<=r.limit and occupied[slot] do slot=slot+1 end
  if slot>r.limit then reject('Resource is busy',field,d,r);return end
  local old=d.field;release(d);spend(d);d.autoField=nil;d.field=field.id;d.target=r;d.targetSlot=slot;r.slots[d.id]=slot;updateSlots(r);d.state='Travel';d.shotAt=now;p.workField=field.id
  if old~=field.id then dropFieldIfEmpty(p,old) end
  commandReply(pl,payload,'accepted','Drone assigned',field,d,r,slot)
 elseif action=='MineOre' then
  local id=type(payload)=='table' and payload.resourceId or payload
  if type(payload)=='table' and not validCommandId(payload.requestId) then return end
  local function reply(status,reason,r,d)
   commandReply(pl,payload,status,reason,r and r.field,d,r)
   if status=='rejected' then notice(p,reason) end
  end
  if type(payload)=='table' and payload.runId~=data(p).run.id then reply('rejected','Run changed');return end
  if type(id)~='string' or #id>160 then reply('rejected','Invalid rock');return end
  local r=resources[id];local hr=characterRoot(p)
  if not r or r.paid or r.hp<=0 or not r.part.Parent then reply('rejected','That rock has already broken');return end
  if r.field.cfg.SelectionOnly then reply('rejected','Place the mining square to select crystals',r);return end
  p.oreQueue=p.oreQueue or {}
  for index,queued in ipairs(p.oreQueue) do if queued==id then
   if type(payload)=='table' and payload.toggle==true then
    table.remove(p.oreQueue,index);p.publishDirty=true;reply('canceled','Queued order canceled',r)
   else reply('queued','Already queued',r) end
   return
  end end
  if not nearMiningField(hr.Position,r.field) then reply('rejected','Move closer to that rock',r);return end
  if activeAssault(p) or not playerCanMine(p,r.field) then reply('rejected','Clear the guards before mining',r);return end
  if now<r.readyAt then reply('rejected','Rock is still growing',r);return end
  local hasWorker=false;for _,d in ipairs(p.drones) do if not d.carrierId and d.hp>0 and DroneRoles.isWorker(d.role) then hasWorker=true;break end end
  if not hasWorker then reply('rejected','A miner or breaker is needed',r);return end
  local used=0;local mine
  for workerId in pairs(r.slots) do
   used+=1;local worker=drones[workerId]
   if not worker or worker.owner~=pl.UserId then reply('rejected','Another crew is working this rock',r);return end
   mine=worker
  end
  if used>=r.limit then reply('accepted','Crew already working this rock',r,mine);return end
  if #p.oreQueue>=16 then reply('rejected','16 orders queued. Click a queued rock to cancel it',r);return end
  if r.field.cfg.Turrets>0 and r.field.e.phase=='Cleared' then grantClear(p,r.field) end
  p.workField=r.field.id;table.insert(p.oreQueue,r.id);p.publishDirty=true
  local sent=dispatchOreQueue(p)
  if sent[r.id] then reply('accepted',used>0 and 'Helper sent' or 'Miner sent',r,sent[r.id]);return end
  reply('queued','Queued · next available worker',r)
 elseif action=='ReturnCargo' then
  if payload~=nil and (type(payload)~='string' or #payload>160) then return end
  sellBackpack(p,false)
 elseif action=='Patch' then
  local fieldId=type(payload)=='table' and payload.fieldId or payload
  if type(payload)=='table' and not validCommandId(payload.requestId) then return end
  if not R.finite(fieldId) or fieldId%1~=0 then commandReply(pl,payload,'rejected','Invalid field');return end
  local field=scene.patchById[fieldId];local hr=characterRoot(p)
  if field and field.cfg.SelectionOnly then return end
  if not field or (hr.Position-field.center).Magnitude>(C.CommandRadius or 90) then commandReply(pl,payload,'rejected','Too far from field',field);return end
  if not field.cfg.AlwaysUnlocked and not Shops.unlocked(data(p),field.cfg.Key) then commandReply(pl,payload,'rejected','Buy access in the previous mineral shop first',field);return end
  local can=playerCanMine(p,field)
  if can and field.cfg.Turrets>0 and field.e.phase=='Cleared' then grantClear(p,field) end
  if can then
   if not nearMiningField(hr.Position,field) then commandReply(pl,payload,'rejected','Move closer to the mining area',field);return end
   if activeAssault(p) then commandReply(pl,payload,'rejected','Recall fighting drones first',field);return end
   local assigned=0
   for _,d in ipairs(p.drones) do
    if not d.carrierId and d.hp>0 and DroneRoles.isWorker(d.role) then
     local old=d.field
     if old~=field.id then release(d);spend(d);d.field=field.id;d.state='Travel';d.shotAt=now end
     d.autoField=field.id;d.commandOutAt=nil;assigned+=1
     if old~=field.id then dropFieldIfEmpty(p,old) end
    end
   end
   if assigned==0 then
    local reason='An available mining drone is needed'
    commandReply(pl,payload,'rejected',reason,field);notice(p,reason);return
   end
   if p.workField~=field.id then p.oreQueue={} end
   p.workField=field.id
   if field.junk then notice(p,'Crew assigned to '..(field.junkTheme or 'salvage')..'. Press Recall to stop.') end
   commandReply(pl,payload,'accepted',field.junk and 'Clearing order accepted' or 'Mining area assigned',field)
  else
   local fleet={}
   for _,d in ipairs(p.drones) do
    if not d.carrierId and d.hp>0 and (DroneRoles.combat(d.role) or d.role=='Medic') and R.allowed(d.owner,pl.UserId,d.state) then table.insert(fleet,d) end
   end
   local fighters=0;for _,d in ipairs(fleet) do if d.role~='Medic' then fighters+=1 end end
   if fighters==0 then commandReply(pl,payload,'rejected','Reprint a fighting drone first',field);return end
   p.oreQueue={};p.workField=nil
   -- Living replacements may join at any time. Repeating a guard order does
   -- not restart an existing attack or refresh its once-per-life entry shield.
   for _,d in ipairs(fleet) do
    local old=d.field
    if old~=field.id then release(d);spend(d);d.field=field.id;d.state='Travel';d.shotAt=now end
    d.autoField=field.id
    if old~=field.id then dropFieldIfEmpty(p,old) end
   end
   R.begin(field.e);wakeTurrets(field,pl)
   if R.enroll(field.e,pl.UserId,data(p).run.id,fleet) then
    for _,d in ipairs(fleet) do
     d.guardShieldLives=d.guardShieldLives or {}
     if d.guardShieldLives[field.id]~=d.life then
      d.shield=field.e.roster[d.id].stats.entryShield or 0;d.guardShieldLives[field.id]=d.life
     end
    end
   end
   commandReply(pl,payload,'accepted','Fighting guards',field)
  end
 elseif action=='Sell' then
  sellBackpack(p,false)
 elseif action=='BuyPack' or action=='ChooseCard' or action=='Prestige' then
  if not economyAction(p,pl,action,payload) then return end
 end
 p.publishDirty=true
end
command.OnServerEvent:Connect(commandPlayer)
local addPlayer
local function failPendingJoin(uid,why)
 local waiting=scene.pendingJoins[uid];scene.pendingJoins[uid]=nil
 if waiting and waiting.Parent then
  waiting:SetAttribute('MA_SaveStatus','Previous profile session unavailable — no defaults written')
  waiting:SetAttribute('MA_Notice',why)
 end
end
local function drainPendingJoin(uid,previous)
 if profiles[uid] or scene.loading[uid] then return end
 local waiting=scene.pendingJoins[uid];scene.pendingJoins[uid]=nil
 if waiting and waiting~=previous and waiting.Parent then task.spawn(addPlayer,waiting) end
end
addPlayer=function(pl)
 local current=profiles[pl.UserId]
 if current then
  -- PlayerAdded can race ahead of PlayerRemoving. A distinct same-ID Player
  -- must wait for the prior session even before its leave handler starts.
  if current.player~=pl and pl.Parent then scene.pendingJoins[pl.UserId]=pl end
  return
 end
 if scene.loading[pl.UserId] then
  if scene.loading[pl.UserId]~=pl then scene.pendingJoins[pl.UserId]=pl end
  return
 end
 scene.loading[pl.UserId]=pl
 pl:SetAttribute('MA_SaveStatus','Loading profile...')
 -- A prior bounded final-release attempt may have failed after its Player
 -- left. Recover that exact session before loading again; the manager's local
 -- lease guard would otherwise block every later reconnect in this server.
 local orphan=store.sessions[pl.UserId]
 if orphan and not orphan.closed then
  local resolved=true
  if orphan.readOnly then resolved=store:reconcile(orphan) end
  if resolved and not orphan.closed then resolved=store:release(orphan) end
  if not resolved then
   scene.loading[pl.UserId]=nil
   if pl.Parent then pl:SetAttribute('MA_SaveStatus','Previous profile session unavailable — no defaults written');pl:SetAttribute('MA_Notice','Previous session still needs safe reconciliation; try again later.') end
   drainPendingJoin(pl.UserId,pl);return
  end
 end
 -- Release pass, Dec 1: a failed load left the player in the server with no
 -- profile, no drones and a 12 px status line. A busy store or the last
 -- server's lock (180 s after a crash) usually clears, so try again for a
 -- while; if it never does, send them out with a plain message. Nothing is
 -- ever written without a loaded profile.
 local session,err
 local waits={4,8,15,25,40}
 for attempt=1,#waits+1 do
  session,err=store:load(pl.UserId)
  if session or not pl.Parent then break end
  if (err~='load-unavailable' and err~='session-locked') or attempt>#waits then break end
  pl:SetAttribute('MA_SaveStatus','Loading your save... try '..(attempt+1)..' of '..(#waits+1))
  task.wait(waits[attempt])
 end
 scene.loading[pl.UserId]=nil
 if not session then
  if pl.Parent then
   pl:SetAttribute('MA_SaveStatus','Profile unavailable — no defaults written');pl:SetAttribute('MA_Notice',tostring(err))
   if not preview then pl:Kick('Your save could not be loaded, so nothing was changed. Please join again in a couple of minutes. ('..tostring(err)..')') end
  end
  drainPendingJoin(pl.UserId,pl);return
 end
 if not pl.Parent then
  -- The first Player left while loading. Finish releasing its acquired lease
  -- before starting one queued replacement; uncertain storage never falls back
  -- to a new profile or bypasses that lease.
  local released=false
  for attempt=1,3 do
   if session.readOnly then store:reconcile(session) end
   if session.closed or store:release(session) then released=true;break end
   task.wait(.2*attempt)
  end
  if released then drainPendingJoin(pl.UserId,pl)
  else failPendingJoin(pl.UserId,'Previous session could not be safely released; try again later.') end
  return
 end
 -- Clear obsolete transient tokens; permanent plot unlocks are retained.
 session.data.run.entitlements={}
 local p={player=pl,session=session,drones={},tokens=7,bucketAt=now,busy=false,dirty=false,leaving=false,publishDirty=true,crew=CrewAbilities.new()}
 profiles[pl.UserId]=p
 pl:SetAttribute('MA_TestingEnabled',preview);pl:SetAttribute('MA_DevToolsEnabled',RunService:IsStudio());pl:SetAttribute('MA_NoRestock',false)
 -- Studio only (a throwaway preview save): setting MA_DevGrantCash on the
 -- player from a server command adds that much money, to test the Gear Shop.
 if inStudio then
  -- Studio only: setting MA_DevNap on the player from a server command
  -- empties the crew's batteries, so a nap can be watched without digging.
  pl:GetAttributeChangedSignal('MA_DevNap'):Connect(function()
   if pl:GetAttribute('MA_DevNap')==nil then return end
   pl:SetAttribute('MA_DevNap',nil)
   for _,d in ipairs(p.drones or {}) do if (d.stats.batteryCapacity or 0)>0 then d.battery=0 end end
  end)
  -- Studio only: the automation drones (Helpers). MA_DevHelpers
  -- 'vacbot=1,seller=2,charger=1' sets those gear levels; MA_DevFill adds
  -- that many units of rock to the bag; MA_DevFlag (a Vector3) plants the
  -- crew's dig there, as a first shovel dig does.
  pl:GetAttributeChangedSignal('MA_DevHelpers'):Connect(function()
   local spec=pl:GetAttribute('MA_DevHelpers');if spec==nil then return end
   pl:SetAttribute('MA_DevHelpers',nil)
   if type(spec)~='string' then return end
   local gear=data(p).gear;if type(gear)~='table' then gear={};data(p).gear=gear end
   for id,n in spec:gmatch('(%w+)=(%d+)') do
    local entry=Shops.GEAR_BY_ID[id]
    if entry then gear[id]=math.clamp(tonumber(n) or 0,0,entry.max) end
   end
   p.publishDirty=true
  end)
  pl:GetAttributeChangedSignal('MA_DevFill'):Connect(function()
   local n=pl:GetAttribute('MA_DevFill');if n==nil then return end
   pl:SetAttribute('MA_DevFill',nil)
   if type(n)~='number' or n<1 or n>1000 then return end
   local ore=Config.DigCube.ORES[1]
   Pro.addCargo(data(p),Workshop.saleCargo(ore.material,2,true,Workshop.PITY_PERCENT,150,0,'Original'),math.floor(n),scene.bagCapacity(p))
   p.dirty=true;p.publishDirty=true
  end)
  pl:GetAttributeChangedSignal('MA_DevFlag'):Connect(function()
   local at=pl:GetAttribute('MA_DevFlag');if at==nil then return end
   pl:SetAttribute('MA_DevFlag',nil)
   if typeof(at)=='Vector3' then scene.digSetFlag(p,at) end
  end)
  pl:GetAttributeChangedSignal('MA_DevGrantCash'):Connect(function()
   local n=pl:GetAttribute('MA_DevGrantCash');if n==nil then return end
   pl:SetAttribute('MA_DevGrantCash',nil)
   if type(n)~='number' or n<=0 or n>1e6 or n%1~=0 then return end
   transact(p,'devcash:'..Http:GenerateGUID(false),function(copy)
    copy.run.wallet.Quartz+=n;copy.run.credits=copy.run.wallet.Quartz;return {n=n}
   end,function() notice(p,'Studio test cash +'..n);p.publishDirty=true end)
  end)
 end
 pl:SetAttribute('MA_TestLoadoutLabel','Use RANDOM LOADOUT for 2–5 random drones')
 local spawnAt=(scene.spawnPosition or home)+Vector3.new(0,4,0)
 local function character(ch)
  local hr=ch:WaitForChild('HumanoidRootPart',10)
  if not hr or not pl.Parent then return end
  local firstField=scene.runStart or scene.fields[1].center
  if scene.fieldTools then scene.fieldTools:clear(p) end
  p.hazardAt={}
  -- Cozy (owner, Nov 26: "no dying"): nothing takes health, and health is
  -- endless so no hit of any size can bring it to zero (seen in Play: a
  -- 150 hit on 100 health killed in one step, before any restore could run).
  -- Anything that lowers it is undone at once; a body never falls apart.
  -- (Locked ground hurt for a while on Nov 27; now its borders stop you.)
  local humanoid=ch:FindFirstChildOfClass('Humanoid') or ch:WaitForChild('Humanoid',5)
  if humanoid then
   -- (Owner, Dec 3, later: dying is back. 100 health, hits take it
   -- (PlayerHazards, locked ground), it comes back on its own; at none you
   -- die, wake on your plot and your drones are printed again there.)
   humanoid.BreakJointsOnDeath=false
   humanoid.MaxHealth=100;humanoid.Health=100
   humanoid.Died:Connect(function() scene.playerDied(p) end)
  end
  p.zoneSafe=nil
  if p.characterReady then leaveField(p,nil,nil,true) end
  p.characterReady=true
  scene.applyWalkSpeed(p)
  -- (After dying you wake on your own plot: scene.playerDied.)
  local wake=p.wakeOnPlot and scene.plotWake(p) or nil
  p.wakeOnPlot=nil
  ch:PivotTo(wake or CFrame.lookAt(spawnAt,Vector3.new(firstField.X,spawnAt.Y,firstField.Z)))
  -- (CharacterAdded comes before the engine puts the body in the world on
  -- the SpawnLocation, which undid the move above: after dying you woke at
  -- the hub, far from your plot and its printers. Seen in play, Dec 7. So
  -- the wake is set again once the body stands in the world.)
  if wake then
   task.spawn(function()
    local t0=os.clock()
    while not ch:IsDescendantOf(workspace) and os.clock()-t0<5 do RunService.Heartbeat:Wait() end
    RunService.Heartbeat:Wait()
    if pl.Character~=ch or not ch:IsDescendantOf(workspace) then return end
    ch:PivotTo(wake)
    local root=ch:FindFirstChild('HumanoidRootPart')
    if root then root.AssemblyLinearVelocity=Vector3.zero end
   end)
  end
  if inStudio and scene.fieldTools and not p.previewToolsGranted then
   p.previewToolsGranted=true;scene.fieldTools:previewLoadout(p)
  end
 end
 p.connection=pl.CharacterAdded:Connect(character)
 if not scene.claimPlot(p) then pl:SetAttribute('MA_Notice','Every plot is taken on this server. You can still dig the open field.') end
 rebuildFleet(p,spawnAt);logistics:create(p);publish(p)
 if pl.Character then task.spawn(character,pl.Character) end
end
Players.PlayerAdded:Connect(function(pl) task.spawn(addPlayer,pl) end)
local function removePlayer(pl)
 local p=profiles[pl.UserId];if not p or p.leaving then return end
 if scene.helpers then scene.helpers:remove(p) end
 p.leaving=true;RoleEffects.ClearAbility(pl.UserId);leaveField(p);if p.connection then p.connection:Disconnect() end
 if scene.fieldTools then scene.fieldTools:clear(p) end
 logistics:remove(p);packDelivery:clear(p);scene.releasePlot(p)
 for _,d in ipairs(p.drones) do if d.digJob then scene.digDrop(d) end;release(d);spend(d);d.model:Destroy();drones[d.id]=nil end
 -- Wait for the one ordered economy operation, then final save/unlock. No default fallback.
 local deadline=os.clock()+12
 while p.busy and os.clock()<deadline do task.wait(.1) end
 local released=false
 if not p.busy then
  if consumableService then consumableService:clear(p) end
  p.session.data.run.entitlements={}
  for attempt=1,3 do
   if p.session.readOnly then local recovered,result=store:reconcile(p.session);if recovered then resolveAfter(p,result) end end
   if p.session.closed then released=true;break end
   local saved=store:release(p.session);if saved then released=true;break end
   if os.clock()>=deadline then break end;task.wait(.2*attempt)
  end
 end
 profiles[pl.UserId]=nil
 if released then drainPendingJoin(pl.UserId,pl)
 else failPendingJoin(pl.UserId,'Previous session could not be safely released; try again later.') end
end
Players.PlayerRemoving:Connect(removePlayer)
for _,pl in ipairs(Players:GetPlayers()) do task.spawn(addPlayer,pl) end
-- The automation drones (Config.Helpers: vacuum, seller and charger drones).
scene.helpers=Config.Helpers.new({net=net,profiles=profiles,
 -- (Every drone pulls a geode, the helpers too: scene.geodeHelper.)
 geode=function(p,index) return scene.geodeHelper(p,index) end,
 now=function() return now end,home=function() return home end,
 -- They fly, steer and nap the miners' way (owner, Nov 27: "standardize
 -- this"): the same Feel flight, the swarm grid the crew steers in, and the
 -- crew's nap (a quiet spot just off your plot, else beside you).
 feel=Feel,nap=scene.NAP,
 -- (far from you they catch up the crew's way: Helpers catchUp)
 drop=Shops.SkyStation.DROP,catchUp=Shops.SkyStation.CATCH_UP,sky=Shops.SkyStation,gliding=function(p) return scene.hasGliders(p) end,
 dropPlan=function(p,pos) p.dropBatch=p.dropBatch or {};return Shops.SkyStation.dropPlan(p.dropBatch,pos,now) end,inSky=function(y) return Config.DigCube.inSky(y) end,
 swarm=function(pos,id,weight,flock) return Feel.swarmOffset(pos,id,swarmGrid,weight,flock) end,
 clear=scene.clearOfFolk, -- (no flying into the rock folk)
 groundBelow=function(at)
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
  local skip={droneFolder}
  for _,pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(skip,pl.Character) end end
  params.FilterDescendantsInstances=skip
  local hit=workspace:Raycast(at,Vector3.yAxis*-120,params)
  return hit and hit.Position or nil
 end,
 napSpot=function(h) return scene.napSpot({pos=h.pos,slot=#(h.p.drones or {})+(h.rank or h.index)},h.p,characterRoot(h.p)) end,
 root=characterRoot,healthy=healthy,
 -- (The intro's drone comes down from high over you and ahead: scene.introDrone.)
 spawnAt=function(p)
  if not p.introFlyIn then return nil end
  p.introFlyIn=nil
  local hr=characterRoot(p)
  if not hr then return nil end
  local look=hr.CFrame.LookVector
  local flat=Vector3.new(look.X,0,look.Z);flat=flat.Magnitude>.01 and flat.Unit or Vector3.zAxis
  return hr.Position+flat*36+Vector3.new(0,48,0)
 end,
 ready=function(p) return p.characterReady==true and p.drones~=nil and p.session~=nil and p.session.data~=nil end,
 gearLevel=function(p,id) return Shops.gearLevel(data(p),id) end,
 -- Research drones (the item loop, Items): formulas held, which one shell
 -- `index` copies, room in the toolbar, and the copy itself.
 sources=function(p) return Shops.Items.totalSources(data(p)) end,
 sourceFor=function(p,index) return Shops.Items.gadgetOf(data(p),index,scene.itemGear(p)) end,
 bodies=function(p) return scene.itemBodies(p) end,
 shellDef=function(shell) return Shops.Items.SHELL[shell] end,
 -- (Bodies wearing a Roller shell: your ride, Shops.RollerMount.)
 rollers=function(p,n) if scene.rollers then scene.rollers.own(p.player,n>0) end end,
 bodyCore=function(p,index) local body=Shops.Items.bodies(data(p),scene.itemGear(p))[index];return Shops.Items.coreLevel(body) end,
 itemRoom=function(p,kind) return Shops.Items.room(data(p),kind,scene.itemComing(p.player.UserId,kind)) end,
 giveItem=function(p,kind) return healthy(p) and scene.itemGive(p,kind,'research') end,
 dropItem=function(p,kind,at) return scene.itemDropAt(p,kind,at) end,
 researchTime=function(_,kind) return Shops.Items.researchTime(kind) end,
 -- (No automation drones before a new player's first miner: pickaxe and vacuum only.)
 starting=function(p) return scene.introStep(p)~=nil and p.tutorialTest==true end, -- (a tester's free helpers are grounded during the intro; a new player's bought balls follow them)
 dust=function() return scene.digField and scene.digField.dust or {} end,
 takeDust=function(p,dust,pack) local units,key,color,packed=scene.helperTakeDust(p,dust,pack);if units>0 then p.dirty=true end;return units,key,color,packed end,
 -- (Into the bag whatever its room: a leaving player's hopper and cubes.)
 stowCargo=function(p,key,units) if Pro.addCargo(data(p),key,units,1e9)>0 then p.dirty=true;p.publishDirty=true end end,
 -- (A seller that dies carrying a cell: the cell goes back into your pack, Helpers H:kill.)
 returnCell=function(p,h) if Pro.returnDelivery(data(p),Workshop.emptierId(data(p).run.id,h.index)) then p.dirty=true;p.publishDirty=true end end,
 -- (Where a printed helper starts again: its printer, after the miners'.)
 printSpot=function(p,h) return scene.printSpot(p,h) end,
 notice=function(p,message) notice(p,message) end,
 addCargo=function(p,key,units)
  local accepted=Pro.addCargo(data(p),key,units,scene.bagCapacity(p))
  if accepted>0 then p.dirty=true;p.publishDirty=true
  elseif now>=(p.rubbleFullAt or 0) then p.rubbleFullAt=now+4;notice(p,'Bag full  ·  sell to pick up more') end
  return accepted
 end,
 capacity=function(p) return scene.bagCapacity(p) end,
 bagUnits=function(p) return Pro.cargoUnits(data(p)) end,
 eatCargo=function(p,units) local n=Pro.eatCargo(data(p),units);if n>0 then p.dirty=true;p.publishDirty=true end;return n end,
 takeCell=function(p,h,units)
  local profile=data(p)
  local id=Workshop.emptierId(profile.run.id,h.index)
  -- (It asks only with nothing on its rope: one still under its id is stale.)
  if Pro.returnDelivery(profile,id) then p.dirty=true end
  local bag=Pro.takeCell(profile,id,units,Http:GenerateGUID(false))
  if not bag then return false,nil end
  p.dirty=true;p.publishDirty=true
  -- The cell's colour: its richest rock's ore colour.
  local best,bestN=nil,0
  for key,n in pairs(bag) do if n>bestN then best,bestN=key,n end end
  local item=best and Workshop.saleItem(best)
  local c=item and item.color
  return true,c and Color3.fromRGB(c[1],c[2],c[3]) or Color3.fromRGB(190,176,160)
 end,
 sellCell=function(p,h)
  local profile=data(p)
  local ok,result=Pro.sellCell(profile,Workshop.emptierId(profile.run.id,h.index),prices)
  if not ok then return false,0 end
  p.dirty=true;p.publishDirty=true
  scene.orderTick(p,'sell',result.credits)
  -- (Blind playtest, Dec 4: the cash jumped and nothing said why.)
  if (result.credits or 0)>0 then notice(p,'Seller drone  ·  +$'..tostring(math.floor(result.credits))) end
  return true,result.credits
 end,
 stations=function()
  local out={}
  for _,station in ipairs({scene.converter or scene.packStation,shopStations.Quartz}) do
   if station and station:IsA('BasePart') then table.insert(out,station.Position+Vector3.yAxis*(station.Size.Y*.5)) end
  end
  if scene.groundSell then table.insert(out,scene.groundSell.Position+Vector3.yAxis*(scene.groundSell.Size.Y*.5)) end
  return out
 end})
-- Locked ground (DigCube.lockedAt). Owner, Dec 3: "keep the border
-- gradients, but you can pass through now. instead you start to take damage
-- with a pulsing vignette. the damage increase over time. and it starts with
-- very little damage as a warning". (Before: solid walls stopped you and the
-- server put back anyone found past them.) Nobody dies (Nov 26), so the
-- damage is its own meter, strain, 0..1, not the humanoid's health: on
-- locked ground it rises at STRAIN_RATE+STRAIN_GROW*t^2 per second (t: seconds
-- since you stepped in), so the first seconds barely touch it and it runs
-- out in about 16; on open ground it falls back at STRAIN_HEAL a second. At
-- 1 you collapse: back to where you last stood on open ground, knocked
-- down (the storm-rock ragdoll), strain cleared. Published as MA_Strain and
-- MA_StrainRate (the rate's share of STRAIN_RATE_MAX) for the client's
-- pulsing vignette (BorderField).
-- Dying (owner, Dec 3, later: "when you die you wake up on your plot. also
-- for each drone you have there is like a drone printer thingy, and then
-- when you die, it has to reprint your drones (so they dont have to fly
-- back up)"). Each drone has a printer on your plot (a bed under a gantry,
-- in rows along the plot's outer edge: scene.printSpot, scene.printersStep).
-- When you die every drone is gone (the old Destroyed / Reprinting states)
-- and comes back on its own printer, one after another from just after you
-- wake (PRINT.first, PRINT.each). Helper drones are not printed.
-- (Owner, Dec 3, later still: "make sure the printers have timers on them
-- (up to a minute for the best shells) also make them cost money. so you
-- walk over to the main printer kiosk (you get this when you get first
-- drone, and futuer drones add more printers next to it. the kiosk costs
-- MONEY to print the drones . to deincintiize from dying".) Nothing prints
-- by itself any more: your dead drones wait until you pay at the kiosk at
-- the head of the row (E, scene.printPay). A drone costs PRINT.cost by its
-- type's tier (DroneCatalog, 1 to 4), or PRINT.share of the money you had
-- when you died if that is more, and takes PRINT.time seconds on its
-- printer; all the ones you paid for print at once. Each printer shows its
-- price (gold) and then its countdown (green).
-- (Owner, Dec 4: "for drone repriniting, each printer should show a hologram
-- of the drone it will reprint. overall that entire thing should have
-- bigger models, it is tiny adn rather ugly": a printer is 6.4 across under
-- a 7.6 gantry, 8 apart and 7 to a row (4 across, 6 apart, 10 to a row
-- before); the kiosk grew with it. Each printer's head is tagged
-- MA_PrinterHead with its DroneId, and every client floats a turning
-- hologram of that drone over the plate: SkyStation.printerHolos.)
scene.PRINT={gap=8,row=7,hover=3.6,time={12,25,40,60},cost={30,120,500,2000},share=.005}
scene.PRINT_TIER={}
for _,e in ipairs(DroneCatalog.PrestigeRewards or {}) do scene.PRINT_TIER[e.kind]=e.tier end
-- (Dec 8: the automation drones die and print too, Helpers H:kill. A
-- printable is a miner `d` or a helper `h`: scene.printHelper tells which.
-- A helper's tier is its shell's power: 1, 2 or 4 -> 1, 2, 3.)
function scene.printHelper(d) return d.conf~=nil and d.kind~=nil end
function scene.printId(d) return scene.printHelper(d) and d.key or d.id end
function scene.printTier(d)
 if scene.printHelper(d) then return d.power and d.power>=4 and 3 or d.power and d.power>=2 and 2 or 1 end
 return math.clamp(scene.PRINT_TIER[d.owned and d.owned.type or ''] or scene.PRINT_TIER[d.role or ''] or 1,1,4)
end
function scene.printWaiting(d)
 if scene.printHelper(d) then return d.dead~=nil and d.dead.readyAt==math.huge end
 return d.hp<=0 and d.readyAt==math.huge
end
-- Printing now (paid, not done): when it will be ready.
function scene.printingUntil(d)
 if scene.printHelper(d) then return d.dead and d.dead.readyAt<math.huge and d.dead.readyAt>now and d.dead.readyAt or nil end
 return d.hp<=0 and d.readyAt>now and d.readyAt<math.huge and d.readyAt or nil
end
function scene.printCostOf(d) if scene.printHelper(d) then return d.dead and d.dead.cost or 0 end;return d.printCost or 0 end
-- Everything your printers print, in printer order: your miners, then your
-- automation drones.
function scene.printList(p)
 local list=table.clone(p.drones or {})
 if scene.helpers then for _,h in ipairs(scene.helpers:list(p)) do table.insert(list,h) end end
 return list
end
function scene.printIndex(p,d)
 if scene.printHelper(d) then
  return #(p.drones or {})+(scene.helpers and table.find(scene.helpers:list(p),d) or 1)
 end
 return table.find(p.drones or {},d) or d.slot or 1
end
function scene.moneyText(n)
 n=math.floor(n+.5)
 if n>=1e9 then return string.format('$%.1fB',n/1e9) elseif n>=1e6 then return string.format('$%.1fM',n/1e6)
 elseif n>=1e4 then return string.format('$%.1fK',n/1e3) end
 return '$'..n
end
function scene.printPay(p)
 if p.leaving or p.busy or not healthy(p) then return end
 local list={}
 local all=scene.printList(p)
 for _,d in ipairs(all) do if scene.printWaiting(d) then table.insert(list,d) end end
 if #list==0 then return end
 p.printSerial=(p.printSerial or 0)+1
 transact(p,'print:'..p.printSerial..':'..math.floor(now),function(copy)
  copy.run.wallet=copy.run.wallet or {}
  local have=copy.run.wallet.Quartz or 0
  local ids={}
  for _,d in ipairs(list) do
   local cost=scene.printCostOf(d)
   if have>=cost then have-=cost;table.insert(ids,scene.printId(d)) end
  end
  -- With no drone left at all and not enough for even one, the cheapest
  -- prints for everything you have: dying still costs (owner, Dec 3), but it
  -- never strands you with a hand tool (seen in play, Dec 7: died early with
  -- $6 against a $30 print).
  local short=false
  if #ids==0 and #list==#all then
   local pick
   for _,d in ipairs(list) do if not pick or scene.printCostOf(d)<scene.printCostOf(pick) then pick=d end end
   if pick then ids={scene.printId(pick)};have=0;short=true end
  end
  if #ids==0 then return nil,'Not enough money to print a drone' end
  copy.run.wallet.Quartz=have
  return {ids=ids,short=short}
 end,function(result)
  local n=0
  local byId={}
  for _,d in ipairs(scene.printList(p)) do byId[scene.printId(d)]=d end
  for _,id in ipairs(result.ids or {}) do
   local d=byId[id]
   if d and scene.printWaiting(d) then
    local ready=now+scene.PRINT.time[scene.printTier(d)]
    if scene.printHelper(d) then d.dead.readyAt=ready else d.readyAt=ready end
    n+=1
   end
  end
  if result.short then notice(p,'Printing one for all you had. Mine to print the rest.')
  elseif n<#list then notice(p,'Printing '..n..' of '..#list..'. Come back with more money for the rest.') end
  p.printShown=nil;p.publishDirty=true
 end)
end
Players.RespawnTime=3
function scene.plotFloor()
 local D=Config.DigCube
 return D.HUB_GROUND_R<=0 and D.STATION.deck or D.GROUND
end
function scene.plotWake(p)
 local plot=p.plot
 local c,out,right=nil,nil,nil
 if plot and plot.Parent then c,out,right=Config.PlotDisplays.frame(plot) end
 if not c then return nil end
 -- (Not inside something you stood there: the nearest clear spot. Plot-local
 -- x runs along -right; Shops.Decor.frame.)
 local x,z=Shops.Decor.freeSpot(Shops.Decor.placedOf(data(p)))
 local at=c+out*z-right*x
 at=Vector3.new(at.X,scene.plotFloor()+4,at.Z)
 return CFrame.lookAt(at,at-out)
end
function scene.printSpot(p,d)
 local plot=p.plot
 local c,out,right=nil,nil,nil
 if plot and plot.Parent then c,out,right=Config.PlotDisplays.frame(plot) end
 local index=scene.printIndex(p,d)
 if not c then return (scene.spawnPosition or home)+Vector3.new((index-1)%6*4-10,4,10+math.floor((index-1)/6)*4) end
 local P=scene.PRINT
 -- (Rows of seven from the far edge, as they always stood, but round
 -- whatever stands on the plot: Shops.Decor.printerSlots.)
 local count=#(p.drones or {})
 local sig=(p.decorSig or '')..'#'..count
 if not p.printSlots or p.printSlots.sig~=sig then
  p.printSlots={sig=sig,list=Shops.Decor.printerSlots(Shops.Decor.placedOf(data(p)),math.max(count,index))}
 end
 local slot=p.printSlots.list[index]
 if not slot then
  local row=math.floor((index-1)/P.row)
  local col=(index-1)%P.row
  slot=Vector2.new(29-col*P.gap,Config.PlotDisplays.HALF-8-row*P.gap)
 end
 local at=c+out*slot.Y-right*slot.X
 return Vector3.new(at.X,scene.plotFloor()+P.hover,at.Z)
end
function scene.printersStep(p)
 local plot=p.plot
 if not plot or not plot.Parent or plot:GetAttribute('Owner')~=p.player.UserId then return end
 local count=#(p.drones or {})
 if p.printerCount==count and p.printerDecor==p.decorSig and plot:FindFirstChild('Printers') then scene.printerLabels(p);return end
 p.printerDecor=p.decorSig
 if count==0 then local gone=plot:FindFirstChild('Printers');if gone then gone:Destroy() end;p.printerCount=0;return end
 local list=scene.printList(p)
 local ids={}
 for i,d in ipairs(list) do ids[i]=tostring(scene.printId(d)) end
 local count=table.concat(ids,'|') -- (rebuilt when the drones it prints change, not only their number)
 if p.printerCount==count and plot:FindFirstChild('Printers') then scene.printerLabels(p);return end
 if #list==0 then local gone=plot:FindFirstChild('Printers');if gone then gone:Destroy() end;p.printerCount=count;return end
 local old=plot:FindFirstChild('Printers');if old then old:Destroy() end
 local c,out=Config.PlotDisplays.frame(plot)
 if not c then return end
 p.printerCount=count
 local model=Instance.new('Model');model.Name='Printers'
 local STEEL,DARK,MINT=Color3.fromRGB(176,178,184),Color3.fromRGB(96,98,106),Color3.fromRGB(120,232,164)
 local function block(name,size,cf,color,material)
  local b=Instance.new('Part');b.Name=name;b.Size=size;b.CFrame=cf;b.Color=color;b.Material=material or Enum.Material.SmoothPlastic
  b.Anchored=true;b.CanCollide=false;b.CanTouch=false;b.CanQuery=false
  b.TopSurface=Enum.SurfaceType.Smooth;b.BottomSurface=Enum.SurfaceType.Smooth;b.Parent=model
  return b
 end
 local floor=scene.plotFloor()
 for _,d in ipairs(list) do
  local s=scene.printSpot(p,d)
  local base=CFrame.lookAt(Vector3.new(s.X,floor,s.Z),Vector3.new(s.X,floor,s.Z)-out)
  -- (No two faces share a plane: each piece stands on or butts the next.)
  block('Bed',Vector3.new(6.4,.6,6.4),base*CFrame.new(0,.3,0),STEEL,Enum.Material.Metal)
  block('Plate',Vector3.new(5.2,.16,5.2),base*CFrame.new(0,.68,0),DARK)
  local pad=block('Pad',Vector3.new(4.2,.06,4.2),base*CFrame.new(0,.79,0),MINT,Enum.Material.Neon)
  pad.Transparency=.35
  block('Post',Vector3.new(.8,7,.8),base*CFrame.new(-2.8,4.1,2.8),DARK,Enum.Material.Metal)
  block('Post',Vector3.new(.8,7,.8),base*CFrame.new(2.8,4.1,2.8),DARK,Enum.Material.Metal)
  block('Gantry',Vector3.new(4.8,.8,.8),base*CFrame.new(0,7.2,2.8),STEEL,Enum.Material.Metal)
  block('Arm',Vector3.new(.5,.5,2.6),base*CFrame.new(0,7.2,1.1),STEEL,Enum.Material.Metal)
  local head=block('Head',Vector3.new(.9,.9,.9),base*CFrame.new(0,6.9,0),MINT,Enum.Material.Neon)
  game:GetService('CollectionService'):AddTag(head,'MA_PrinterHead')
  head:SetAttribute('Hover',6.9-scene.PRINT.hover)
  -- Its price, then its countdown (scene.printerLabels).
  local board=Instance.new('BillboardGui');board.Name='Timer';board.Size=UDim2.fromScale(7,2.2);board.StudsOffset=Vector3.new(0,2.4,0)
  board.MaxDistance=140;board.LightInfluence=0;board.Enabled=false;board.Parent=head
  local label=Instance.new('TextLabel');label.Name='Text';label.BackgroundTransparency=1;label.Size=UDim2.fromScale(1,1)
  label.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Heavy);label.TextScaled=true;label.Text=''
  label.TextColor3=MINT;label.Parent=board
  local stroke=Instance.new('UIStroke');stroke.Thickness=2.5;stroke.Color=Color3.fromRGB(24,22,30);stroke.Parent=label
  head:SetAttribute('DroneId',scene.printId(d))
 end
 -- The kiosk at the head of the row: a console you pay at (E).
 do
  local P=scene.PRINT
  local c2,out2,right2=Config.PlotDisplays.frame(plot)
  local at=c2+out2*(Config.PlotDisplays.HALF-8)+right2*(-29-P.gap)
  local base=CFrame.lookAt(Vector3.new(at.X,floor,at.Z),Vector3.new(at.X,floor,at.Z)-out2)
  block('KioskFoot',Vector3.new(4.4,.6,4.4),base*CFrame.new(0,.3,0),STEEL,Enum.Material.Metal)
  block('KioskPost',Vector3.new(1.8,3.6,1.8),base*CFrame.new(0,2.4,0),DARK,Enum.Material.Metal)
  local desk=block('Kiosk',Vector3.new(4.6,.7,3.2),base*CFrame.new(0,4.5,-.4)*CFrame.Angles(math.rad(-28),0,0),STEEL,Enum.Material.Metal)
  block('KioskScreen',Vector3.new(3.8,.12,2.4),base*CFrame.new(0,4.5,-.4)*CFrame.Angles(math.rad(-28),0,0)*CFrame.new(0,.41,0),Color3.fromRGB(255,196,56),Enum.Material.Neon)
  local prompt=Instance.new('ProximityPrompt');prompt.Name='PrintDrones';prompt.ActionText='Print drones';prompt.ObjectText='Printer'
  prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX;prompt.HoldDuration=.4
  prompt.MaxActivationDistance=12;prompt.RequiresLineOfSight=false;prompt.Enabled=false;prompt.Parent=desk
  prompt.Triggered:Connect(function(pl) if pl==p.player then scene.printPay(p) end end)
 end
 p.printShown=nil
 model.Parent=plot
 scene.printerLabels(p)
end
-- What each printer and the kiosk read right now (written only on change).
function scene.printerLabels(p)
 local model=p.plot and p.plot:FindFirstChild('Printers')
 if not model then return end
 local GOLD,MINT=Color3.fromRGB(255,196,56),Color3.fromRGB(120,232,164)
 local byId={}
 for _,d in ipairs(scene.printList(p)) do byId[scene.printId(d)]=d end
 local owed,waiting=0,0
 local shown=p.printShown or {};p.printShown=shown
 for _,head in ipairs(model:GetChildren()) do
  local d=head.Name=='Head' and byId[head:GetAttribute('DroneId')]
  local board=head:FindFirstChild('Timer')
  if board then
   local text,color='',MINT
   local until_=d and scene.printingUntil(d)
   if d and scene.printWaiting(d) then
    text=scene.moneyText(scene.printCostOf(d));color=GOLD
    owed+=scene.printCostOf(d);waiting+=1
   elseif until_ then
    local left=math.ceil(until_-now)
    text=string.format('%d:%02d',math.floor(left/60),left%60)
   end
   if shown[head]~=text then
    shown[head]=text
    board.Enabled=text~=''
    local label=board:FindFirstChild('Text')
    if label then label.Text=text;label.TextColor3=color end
   end
  end
 end
 local desk=model:FindFirstChild('Kiosk')
 local prompt=desk and desk:FindFirstChild('PrintDrones')
 if prompt then
  local text=waiting>0 and (waiting..(waiting==1 and ' drone, ' or ' drones, ')..scene.moneyText(owed)) or ''
  if shown.kiosk~=text then
   shown.kiosk=text
   prompt.Enabled=waiting>0;prompt.ObjectText=text
  end
 end
end
function scene.playerDied(p)
 if p.leaving then return end
 p.wakeOnPlot=true
 p.strain,p.strainFor,p.strainRate=0,0,0
 p.lifting=nil
 p.player:SetAttribute('MA_DiedAt',now)
 pcall(function() scene.digRelease(p);scene.digShovelBack(p) end)
 local P=scene.PRINT
 local n=0
 local share=math.floor(Shops.balance(data(p),'Quartz')*P.share)
 for _,d in ipairs(p.drones or {}) do
  if d.hp>0 then
   if d.digJob then scene.digDrop(d) end
   d.nap=nil;d.dropIn=nil
   kill(d)
   -- Waiting for you to pay at the kiosk (scene.printPay).
   d.readyAt=math.huge
   d.printCost=math.max(P.cost[scene.printTier(d)],share)
   n+=1
  end
 end
 -- (Dec 8: the automation drones too; they kept following you before.)
 if scene.helpers then
  n+=scene.helpers:kill(p,function(h) return math.max(P.cost[scene.printTier(h)],share) end)
 end
 p.printShown=nil
 if n>0 then notice(p,'Your drones are down. Pay at the printer kiosk on your plot to print them.') end
end
-- The crew after a trip (it replaced SkyStation.catchUp). Owner, Dec 3,
-- later: "when falling down, your drones dont fall at first. then once you
-- land, your drones fly down and hit the ground with a mettalic thud ...
-- make them appear sort of randomly scattered where you land. then they
-- brush off and fly into formation". A following drone far from you: up on
-- the station it jumps to you (the lift draws that); while you are still
-- coming down it waits where it is; once you stand on the ground each one
-- is given a spot 5 to 13 studs round you and dropped onto it, one after
-- another (d.dropIn, droneStep).
-- (Owner, Dec 8: paragliders for drones. Bought once at the Basic Shop,
-- Shops 'glide1': the crew and the automation drones glide in after you
-- instead of slamming down, SkyStation.GLIDE.)
function scene.hasGliders(p) return Shops.gearValue(data(p),'glider')>=1 end
function scene.crewCatchUp(p,hr)
 local D=Config.DigCube
 local Sky=Shops.SkyStation
 local glide=scene.hasGliders(p)
 local pos=hr.Position
 local low=not D.inSky(pos.Y)
 local landed=low and math.abs(hr.AssemblyLinearVelocity.Y)<4
 local params
 local n=0
 for _,d in ipairs(p.drones or {}) do
  if d.state=='Follow' and d.hp>0 and not d.dropIn and d.pos and (d.pos-pos).Magnitude>Sky.CATCH_UP then
   if not low then
    local a=(d.slot or d.id or 0)*2.39996
    local at=pos+Vector3.new(math.cos(a)*6,6,math.sin(a)*6)
    d.pos=at;d.goal=at;d.velocity=Vector3.zero;d.flightSteering=Vector3.zero;d.descentOrigin=nil
   elseif landed then
    if not params then
     params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
     local skip={droneFolder}
     for _,pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(skip,pl.Character) end end
     params.FilterDescendantsInstances=skip;params.RespectCanCollide=true
    end
    p.dropBatch=p.dropBatch or {}
    local x,z,at,rest=Sky.dropPlan(p.dropBatch,pos,now)
    local hit=workspace:Raycast(Vector3.new(x,pos.Y+12,z),Vector3.new(0,-60,0),params)
    local to=Vector3.new(x,(hit and hit.Position.Y or pos.Y-3)+1.5,z)
    -- (Paragliders, Shops 'glide1': it glides in and is up again at once.)
    if glide then
     d.dropIn={at=at,to=to,rest=Sky.GLIDE.rest,glide=true,seed=math.random()*100}
     d.pos=Sky.glidePath(to,now-at,d.dropIn.seed)
    else
     d.dropIn={at=at,to=to,rest=rest}
     d.pos=to+Vector3.yAxis*Sky.DROP.height
    end
    d.goal=d.pos;d.velocity=Vector3.zero;d.flightSteering=Vector3.zero;d.descentOrigin=nil
    n+=1
   end
  end
 end
end
scene.zone={every=.25,at=0}
scene.STRAIN_RATE,scene.STRAIN_GROW,scene.STRAIN_HEAL,scene.STRAIN_RATE_MAX=.008,.0006,.15,.2
function scene.zoneStep(_dt: number)
 -- DigCube is only a local inside the dig-field block above; out here it was
 -- a nil global and this, the Heartbeat's first call, stopped every tick.
 local DigCube=Config.DigCube
 local Z=scene.zone
 if now<Z.at then return end
 Z.at=now+Z.every
 -- Extraction pads: stand on one to be lifted to the sky station.
 if scene.skyHub then
  Shops.SkyStation.step(DigCube,{root=characterRoot,grounded=function(p) local step=scene.introStep(p);return step==3 or step==4 end,
   -- (a pad you have not bought only shows its lock: nothing is said, owner Dec 8)
   padOpen=function(p,ore) return Shops.padsOpen(data(p))>=ore end,onLift=function(p) p.zoneSafe=nil;notice(p,'Back on the station.');local hr=characterRoot(p);if hr then scene.crewCatchUp(p,hr) end end},profiles,Z.every)
 end
 for _,p in pairs(profiles) do
  -- Drone count opens the ore rings (DigCube.RING_DRONES); the depth you
  -- can dig (Shops.GEAR 'depth'). Published for the veils, the pickaxe and
  -- the HUD.
  local profile=data(p)
  -- (Dec 6: counted from the drones themselves, Shops.cores: a merged
  -- drone's core is worth what went into it. It was the miners plus the
  -- helper shells owned.)
  scene.itemBodies(p)
  local count=Shops.cores(profile)
  -- (Told once, as the merge machine opens.)
  if p.droneCount and p.droneCount<Shops.Items.MERGE_AT and count>=Shops.Items.MERGE_AT and not scene.introStep(p) then
   notice(p,count..' drone cores · the Merge Machine by the Drone Bay is open')
  end
  -- (And as a shop opens: Shops.STORES. Its kiosk takes its colour back on
  -- the client, TutorialView.)
  if p.droneCount and not scene.introStep(p) then
   for _,st in ipairs(Shops.STORES) do
    if st.drones>0 and p.droneCount<st.drones and count>=st.drones then notice(p,count..' drone cores · the '..st.title..' is open') end
   end
  end
  -- (Dec 3, later: the rings no longer open by themselves. The count is
  -- your drone cores, and the shield is extended at the Shield Shop once
  -- you have enough: Shops.areas, scene.unlockArea. Told once when the
  -- next area comes within reach.)
  local rings=Shops.areas(profile)
  if p.rings~=rings or p.droneCount~=count then
   p.rings,p.droneCount=rings,count
   p.player:SetAttribute('MA_Drones',count);p.player:SetAttribute('MA_Rings',rings)
  end
  local nextOre,nextNeed=Shops.areaNext(profile,DigCube.RING_DRONES)
  if nextOre and count>=nextNeed and not scene.introStep(p) then
   -- (A few seconds in, so it is not lost under the boot screen.)
   if p.areaTold~=nextOre then
    p.areaTellAt=p.areaTellAt or now+6
    if now>=p.areaTellAt then
     p.areaTold,p.areaTellAt=nextOre,nil
     notice(p,count..' drone cores · shield '..(DigCube.ORES[nextOre].ground or DigCube.ORES[nextOre].name)..' at the Shield Shop')
    end
   end
  else p.areaTellAt=nil end
  scene.plotDisplayStep(p)
  scene.decorStep(p)
  scene.printersStep(p)
  local depth=Shops.gearValue(profile,'depth')
  if p.digDepth~=depth then p.digDepth=depth;p.player:SetAttribute('MA_DigDepth',depth) end
  -- (The client counts its own blows with it: CrewView biteShovel.)
  local pickPower=Shops.pick(profile).power
  if p.pickPower~=pickPower then p.pickPower=pickPower;p.player:SetAttribute('MA_PickPower',pickPower) end
  -- (Its beat: how many breaks to it and which, for the toolbar's count bar.)
  local held=Shops.pick(profile)
  local beatKey=held.every and (held.beat or 'burst')..'|'..held.every or nil
  if p.pickBeatKey~=beatKey then p.pickBeatKey=beatKey;p.player:SetAttribute('MA_PickEvery',beatKey) end
  -- Orders: a new day's three, the levels, and what the client draws.
  for _,q in pairs(profiles) do if q~=p and not q.leaving then scene.friendsWith(p,q) end end
  local Orders=Shops.Orders
  -- (The day's pay and money goals follow your next Drone's price: Orders.DAILY_PAY.)
  if Orders.roll(profile,math.floor(os.time()/86400),rings,Shops.Daily.base(profile)) then p.dirty=true;p.ordersDirty=true end
  scene.orderTick(p,'drones',count);scene.orderTick(p,'depth',depth)
  if p.ordersDirty or not p.ordersSent then
   p.ordersDirty=false;p.ordersSent=true
   local public=Orders.public(profile)
   -- (Only the Foreman's line until the daily rung: scene.OPENS.)
   if not scene.opened(p,'daily') then public.daily={} end
   p.player:SetAttribute('MA_Orders',Http:JSONEncode(public))
  end
  -- The rock folk's quests (Shops.RockFolk), and what their thanks are
  -- worth now (the card shows a new quest's pay before you take it).
  local rockBase=Shops.Daily.base(profile)
  if p.rocksDirty or not p.rocksSent or p.rockBase~=rockBase then
   p.rocksDirty=false;p.rocksSent=true;p.rockBase=rockBase
   p.player:SetAttribute('MA_RockBase',rockBase)
   p.player:SetAttribute('MA_Rocks',Http:JSONEncode(Shops.RockFolk.public(profile)))
  end
  local hr=characterRoot(p)
  if hr then
   local pos=hr.Position
   -- Fallen through the world (under the deepest dig): back to spawn, unhurt.
   if pos.Y<DigCube.GROUND-DigCube.HEIGHT-80 then
    p.player.Character:PivotTo(CFrame.new((scene.spawnPosition or home)+Vector3.new(0,4,0)))
    hr.AssemblyLinearVelocity=Vector3.zero
    p.zoneSafe=nil
   elseif not DigCube.inSky(pos.Y) and DigCube.lockedAt(pos.X,pos.Z,p.rings) then
    p.strainFor=(p.strainFor or 0)+Z.every
    local t=p.strainFor
    local rate=scene.STRAIN_RATE+scene.STRAIN_GROW*t*t
    p.strainRate=rate
    -- (Dec 3, later: dying is back. Locked ground takes your health at that
    -- rate; MA_Strain is the health gone, for the vignette. At none you die
    -- and wake on your plot: scene.playerDied.)
    local humanoid=p.player.Character:FindFirstChildOfClass('Humanoid')
    if humanoid and humanoid.Health>0 then
     humanoid:TakeDamage(rate*Z.every*humanoid.MaxHealth)
     p.strain=1-math.clamp(humanoid.Health/humanoid.MaxHealth,0,1)
     if humanoid.Health<=0 then notice(p,DigCube.farAt(pos.X,pos.Z) and 'Nothing lives in the Far Lands' or 'No shield out there · extend it at the Shield Shop') end
    end
   else
    p.zoneSafe=pos
    p.strainFor,p.strainRate=0,0
    if (p.strain or 0)>0 then p.strain=math.max(0,p.strain-scene.STRAIN_HEAL*Z.every) end
   end
   -- The crew catches up after a drop or a lift (Shops.SkyStation).
   if scene.skyHub then
    scene.crewCatchUp(p,hr)
   end
   -- (Published only when it moves, rounded: a few writes a second at most.)
   local shown=math.floor((p.strain or 0)*100+.5)/100
   local pace=math.floor(math.clamp((p.strainRate or 0)/scene.STRAIN_RATE_MAX,0,1)*20+.5)/20
   if p.player:GetAttribute('MA_Strain')~=shown then p.player:SetAttribute('MA_Strain',shown) end
   if p.player:GetAttribute('MA_StrainRate')~=pace then p.player:SetAttribute('MA_StrainRate',pace) end
  end
 end
end
RunService.Heartbeat:Connect(function(dt: number)
 now=workspace:GetServerTimeNow()
 scene.zoneStep(math.min(dt,.1))
 scene.helpers:step(math.min(dt,.1))
 scene.itemStep()
 scene.labStep()
 scene.meteorStep()
 scene.stepClusterShots()
 discoveries:Step()
 scene.weather:step(now)
 elapsed=math.min(elapsed+math.max(0,dt),C.Tick*(C.MaxCatchup or 6))
 local steps=0
 while elapsed>=C.Tick and steps<(C.MaxCatchup or 6) do
  elapsed=elapsed-C.Tick;steps=steps+1
  for _,field in ipairs(patches) do encounterStep(field) end
  logistics:tick(C.Tick)
  for _,p in pairs(profiles) do
   packDelivery:step(p,now)
   scene.digPresence(p)
   scene.autoField(p)
   recallFromField(p)
   dispatchOreQueue(p)
   if consumableService then consumableService:step(p,C.Tick) end
   if p.ability and p.busy then DroneAbilities.pause(p.ability,C.Tick)
   elseif p.ability and healthy(p) and (p.ability.charge or p.ability.burn or p.ability.swarm) then
    local work=p.ability.burn or p.ability.swarm or p.ability.charge
    local swarm=p.ability.swarm;local burn=p.ability.burn;local charge=p.ability.charge
    DroneAbilities.step(p.ability,now,C.Tick,abilityContext(p,work and work.fieldId or 1,work and work.actorId and drones[work.actorId]),
     swarm and abilityContext(p,swarm.fieldId,swarm.actorId and drones[swarm.actorId]))
    if (burn and not p.ability.burn) or (charge and not p.ability.charge) then
     data(p).run.abilityCooldowns=Pro.clone(p.ability.cooldowns);p.dirty=true;p.publishDirty=true
    end
   end
  end
  pickupStep(C.Tick)
  scene.digStep()
  if scene.runStart then for _,p in pairs(profiles) do scene.assignEmptierPickups(p) end end
  for _,field in ipairs(patches) do if field.junk then scene.dispatchJunk(field) end end
  -- One grid for the crew and the automation drones: they steer round each other.
  local flock={}
  for _,d in pairs(drones) do table.insert(flock,d) end
  swarmGrid=Feel.swarmGrid(scene.helpers and scene.helpers:swarmRecords(flock) or flock)
  for _,p in pairs(profiles) do
   local hr=characterRoot(p)
   local origin=hr and hr.Position
   if origin and scene.flatFields then origin=Vector3.new(origin.X,scene.cruiseFloor(origin.Y),origin.Z) end
   p.followRing=origin and Feel.ringGoals(p.drones,origin,p.followRing,scene.followHeight) or nil
  end
  scene.plotQueues={}
  scene.planMiningStations()
  for _,d in pairs(drones) do
   local warmAt,mining=d.warmAt,d.mining
   droneStep(d,C.Tick)
   -- Report the short charge and its release without waiting for the next
   -- periodic pose update, which can be longer than an upgraded ignition.
   if d.role=='Striker' and d.target and d.target.field.cfg.ContinuousCrystals
    and (d.state=='Warmup' and not warmAt or d.state=='Mine' and not mining) then
    snapshotDrone(d)
   end
  end
  -- Dig: publish this tick's breaks, then the drones that changed chunk,
  -- state or stage, so a break never reaches clients after the next DigOp.
  scene.digFlushOps()
  if not scene.digField.dirty then
   for _,d in pairs(drones) do if d.digDirty then d.digDirty=false;snapshotDrone(d) end end
  end
  scene.flushPlotQueues(C.Tick)
  if scene.fieldTools then scene.fieldTools:step(C.Tick) end
  for _,d in pairs(drones) do
   if d.hp>0 and d.mining and d.target and not d.target.paid and not d.target.field.cfg.SelectionOnly then scene.hazards:beam(d.pos,d.target.part.Position,4,'laser') end
  end
  for _,field in ipairs(patches) do turretStep(field);encounterStep(field) end
 end
 snapshotElapsed=snapshotElapsed+dt;autosaveElapsed=autosaveElapsed+dt
 if snapshotElapsed>=C.Snapshot then
  local snapshotDt=snapshotElapsed;snapshotElapsed=0
  local occupants
  -- A drone waiting on its post-flush snapshot goes out after the ops, never
  -- before them (a DigOp must not reach clients ahead of the break op).
  for _,d in pairs(drones) do if not (d.digDirty and scene.digField and scene.digField.dirty) then snapshotDrone(d) end end
  if scene.flatFields then
   for _,p in pairs(profiles) do
    local hr=characterRoot(p)
    p.player:SetAttribute('MA_InSquareField',hr~=nil and scene.insideSquareField(hr.Position))
   end
  end
  scene.publishCharger()
  for _,field in ipairs(patches) do
   if field.cfg.RockModifiers and now>=(field.checkModifiersAt or 0) then
    field.checkModifiersAt=now+1
    scene.stepRockModifiers(field)
   end
   for _,r in ipairs(field.resources) do
    scene.stepGeode(r)
    scene.regrow(r,snapshotDt)
    local solid=not r.paid and not r.sealedDrop and now>=r.readyAt
    if field.junk then
     if r.part.CanQuery~=solid then r.part.CanQuery=solid end
     if solid and not r.part.CanCollide then solid=not scene.junkLandingOccupied(r.position,r.fullSize.Magnitude*.5) end
    elseif solid and not r.part.CanCollide then
     occupants=occupants or Players:GetPlayers()
     solid=scene.rockCanSolidify(r,occupants)
    end
    if r.part.CanCollide~=solid then r.part.CanCollide=solid;r.part.CanTouch=solid and not r.referenceCrystal end
   end
   field.model:SetAttribute('Phase',field.e.phase);field.model:SetAttribute('EncounterId',nil);field.model:SetAttribute('PhaseEndsAt',nil)
   for _,t in ipairs(field.turrets) do
    local watcher: any=t.watcher and profiles[t.watcher];local hr: any=watcher and characterRoot(watcher)
    if t.awake and not hr then
     for uid in pairs(field.e.users) do
      local p=profiles[uid];local candidate=p and characterRoot(p)
      if candidate then t.watcher=uid;hr=candidate;break end
     end
    end
    if t.awake and t.hp>0 and hr then t.model:SetAttribute('WatchPosition',hr.Position) end
   end
   for i=#field.resources,1,-1 do local r=field.resources[i];if r.paid and r.removeAt and now>=r.removeAt and (r.part:GetAttribute('EffectPausedAt') or 0)<=0 then resources[r.id]=nil;r.part:Destroy();table.remove(field.resources,i) end end
   if field.junk then scene.replenishJunk(field);continue end
   local rate,count=respawnRate(field)
   field.model:SetAttribute('MiningDroneCount',count);field.model:SetAttribute('RespawnRate',rate)
   local replenishing=field.e.phase=='Safe' or field.e.phase=='Cleared' or scene.unlockedMiners(field)
   if replenishing then
    if field.cfg.ReferenceCrystals then field.respawnClock=now
    else field.respawnClock+=snapshotDt*rate end
   end
   table.sort(field.respawnQueue,scene.respawnEarlier)
   local replenished=0
   while replenishing and replenished<field.cfg.Count and scene.replacementDue(field,field.respawnQueue[1]) do
    local due=0;for _,vacancy in ipairs(field.respawnQueue) do if scene.replacementDue(field,vacancy) then due+=1 else break end end
    -- A geode reserves five future nodes. Consume five due replenishment tokens,
    -- rather than leaving four immortal retries behind after every shell cycle.
    local spawned,cost=scene.spawnReplacement(field,not field.cfg.ContinuousCrystals and due<5 and 'Crystal' or nil,field.respawnQueue[1])
    if not spawned then
     -- One failed sample set establishes a field-level backoff for every token
     -- already due, rather than re-running 18 raycasts per snapshot for each
     -- blocked missing slot in turn. Future tokens keep their own due times.
     for i=1,due do field.respawnQueue[i].at=field.respawnClock+2 end
     table.sort(field.respawnQueue,scene.respawnEarlier);break
    end
    for _=1,cost do table.remove(field.respawnQueue,1) end
    replenished=replenished+cost
   end
  end
  for _,p in pairs(profiles) do
   if p.ability then
    local encoded=Http:JSONEncode(DroneAbilities.view(p.ability,now))
    if encoded~=p.lastAbilityJSON then p.lastAbilityJSON=encoded;p.player:SetAttribute('MA_Ability',encoded) end
   end
   do
    local encoded=Http:JSONEncode(CrewAbilities.view(p.crew,scene.crewRoles(p),now))
    if encoded~=p.lastCrewJSON then p.lastCrewJSON=encoded;p.player:SetAttribute('MA_Crew',encoded) end
   end
   scene.crewStep(p)
   serviceDeliveries(p);p.player:SetAttribute('MA_InAssault',activeAssault(p))
   scene.publishSquareStatus(p)
   if not p.busy then settleRuntime(p) end
   local profile=data(p)
   -- A plot ends without a payout now: its rock is in your bag, sold at the
   -- counter. Walking onto a sell station with anything in the bag sells it
   -- (a sell pad), once every few seconds.
   if p.digPlotPay then p.digPlotPay=nil;if not p.digPlot then p.digHaul=0 end end
   local units=Pro.cargoUnits(profile)
   scene.tutorialTick(p)
   scene.opensTick(p)
   -- (Owner, Dec 5: "selling should be pressing a button": walking up to a
   -- sell station no longer sells; its prompt does, or U beside it.)
   if healthy(p) and characterRoot(p) and scene.autoSellReady(p,profile,units) then sellBackpack(p,true) end
   if p.publishDirty then p.publishDirty=false;publish(p) end
  end
 end
 if autosaveElapsed>=30 then
  autosaveElapsed=0
  for _,p in pairs(profiles) do
   if not p.busy and not p.leaving then
    p.busy=true;setMotionPaused(p,true)
    task.spawn(function()
     if p.session.readOnly then
      local recovered,result=store:reconcile(p.session);if recovered then resolveAfter(p,result) end
     end
     local ok,err=store:save(p.session)
     if not ok then
      notice(p,'Save delayed: '..tostring(err))
      if p.session.readOnly then local recovered,result=store:reconcile(p.session);if recovered then resolveAfter(p,result) end end
     else p.dirty=false end
     p.busy=false;setMotionPaused(p,not store:healthy(p.session));settleRuntime(p);publish(p)
    end)
   end
  end
 end
end)
-- The cozy benches are drones (owner, Nov 26: "when you sit on a bench it
-- transforms a bit, revealing its a drones a flying up"). When someone sits,
-- the bench gets MA_UpAt (a server time) and every client plays the same lift
-- from it (src/BenchView.lua: the legs fold into cube drones and carry it
-- up); when the last one stands up, MA_DownAt and it sets down. The bench
-- here never moves. A friend can still sit while it wakes; after that its
-- empty seats are switched off until it has landed, so nobody standing under
-- it is pulled into a seat in the air.
do
 local WAKE,LANDED=.9,3.1 -- BenchView B.LIFT: WAKE; LAND+FOLD and a margin
 local root=workspace:FindFirstChild('MiningAway')
 local map=root and root:FindFirstChild('Map')
 local benches=map and map:FindFirstChild('CozyBenches')
 for _,bench in ipairs(benches and benches:GetChildren() or {}) do
  local seats={}
  for _,d in ipairs(bench:GetChildren()) do
   if d:IsA('Seat') and d:GetAttribute('CozyBench')==true then table.insert(seats,d) end
  end
  if #seats==0 then continue end
  local up,serial=false,0
  local function closeEmpty()
   for _,seat in ipairs(seats) do if not seat.Occupant then seat.Disabled=true end end
  end
  local function changed()
   local sitting=0
   for _,seat in ipairs(seats) do if seat.Occupant then sitting+=1 end end
   serial+=1;local mine=serial
   if sitting>0 and not up then
    up=true;bench:SetAttribute('MA_UpAt',workspace:GetServerTimeNow())
    task.delay(WAKE,function() if serial==mine and up then closeEmpty() end end)
   elseif sitting>0 then
    local woke=bench:GetAttribute('MA_UpAt')
    if type(woke)=='number' and workspace:GetServerTimeNow()-woke>=WAKE then closeEmpty()
    else task.delay(WAKE,function() if serial==mine and up then closeEmpty() end end) end
   elseif up then
    up=false;bench:SetAttribute('MA_DownAt',workspace:GetServerTimeNow())
    for _,seat in ipairs(seats) do seat.Disabled=true end
    task.delay(LANDED,function()
     if serial==mine and not up then for _,seat in ipairs(seats) do seat.Disabled=false end end
    end)
   end
  end
  for _,seat in ipairs(seats) do seat:GetPropertyChangedSignal('Occupant'):Connect(changed) end
 end
end
game:BindToClose(function()
 -- Soft shutdown, the sending side: on an update everyone waits a moment in one reserved
 -- server (the holding side at the top of this script) and comes back to the new version,
 -- instead of being kicked. Leaving through the teleport saves them as any leave does.
 if not inStudio and #Players:GetPlayers()>0 then
  pcall(function()
   local Teleport=game:GetService('TeleportService')
   local options=Instance.new('TeleportOptions');options.ShouldReserveServer=true
   Teleport:TeleportAsync(game.PlaceId,Players:GetPlayers(),options)
  end)
 end
 local pending=0
 for _,p in pairs(profiles) do pending=pending+1;task.spawn(function() removePlayer(p.player);pending=pending-1 end) end
 local deadline=os.clock()+25;while pending>0 and os.clock()<deadline do task.wait(.1) end
end)
