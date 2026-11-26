-- One shared upgrade pool. Repeated picks merge into the same stack.
-- These local tuning values travel with the saved offer, so reconnects never reroll.
local W={PACK_BASE=20,PACK_GROWTH=1.35,LEVEL_COST=20,LEVEL_GROWTH=1.7,PRESTIGE_BASE=160}
-- Distinct cargo IDs preserve the older mineral shops and the value of saved ore.
W.CRYSTAL_TIERS={
 {material='Amber',name='Amber',hardness=1,value=1,cracks=3,color={255,153,20}},
 {material='RunRuby',name='Ruby',hardness=3,value=4,cracks=3},
 {material='RunQuartz',name='Quartz',hardness=9,value=16,cracks=3,color={97,177,224}},
 {material='RunViolet',name='Violet',hardness=27,value=64,cracks=5},
 {material='Diamond',name='Diamond',hardness=81,value=256,cracks=7,color={232,181,224}},
}
-- Keep old loose cargo and explicit-value Rock:/Block: keys valid.
W.CRYSTAL_LEGACY={
 {material='Quartz',name='Quartz',hardness=1,value=1,cracks=3},
 {material='RunCobalt',name='Cobalt',hardness=9,value=16,cracks=3},
 {material='RunEmerald',name='Emerald',hardness=81,value=256,cracks=7},
}
W.CRYSTAL_BY_MATERIAL={}
for _,tier in ipairs(W.CRYSTAL_LEGACY) do W.CRYSTAL_BY_MATERIAL[tier.material]=tier end
for _,tier in ipairs(W.CRYSTAL_TIERS) do
 W.CRYSTAL_BY_MATERIAL[tier.material]=tier
end
-- Reach the first permanent gain while the first few cards still feel new.
-- Later goals ask the player to exploit the increasingly valuable deep route.
W.PRESTIGE_GOALS={160,400,1000}
function W.prestigeGoal(completed)
 -- Existing deeper runs never lose earned eligibility during this tuning pass.
 return W.PRESTIGE_GOALS[completed+1] or math.min(1e12,math.floor(360*(1+completed)^1.35))
end
function W.permanentMiningBonus(completed)
 return .5*math.min(completed,3)+.25*math.max(0,completed-3)
end
W.EMPTIERS=3 -- (also the seller drones' delivery ids: Helpers, up to 3)
W.VACUUM_ENABLED=false
W.ORE_REACH_SCALE=.28
W.STARTER_SPECIALISTS={'Needler','Ballcaster','Vacuum','Compactor'}
W.EMPTIER_BATCH=1
W.COURIER_SCAN=.32
W.COURIER_LOWER=.48
W.COURIER_CLOSE=.18
W.COURIER_CONTACT=W.COURIER_SCAN+W.COURIER_LOWER+W.COURIER_CLOSE
W.COURIER_LIFT=.59
W.COURIER_CLEARANCE=6
W.COURIER_APPROACH_RESPONSE=1.85
W.COURIER_SWEEP_SPEED=11
W.COURIER_SWEEP_RISE=5.4
W.COURIER_TURN_RADIUS=15
W.COURIER_HOOK_DROP=4.8
W.COURIER_REEL_TIME=.68
local courierTurnRelease=.32
local function easeClaw(t)
 t=math.clamp(t,0,1)
 return t*t*t*(10+t*(-15+6*t))
end
function W.oreOrientation(seed,packed)
 local n=math.abs(seed)
 local yaw=2*math.pi*(n*381%997)/997
 if packed then return 0,yaw,0 end
 local bearing=2*math.pi*(n*619%991)/991
 local lean=math.rad(14+n*173%39)
 return math.cos(bearing)*lean,yaw,math.sin(bearing)*lean
end
function W.grappleReel(contact,cradle,elapsed,reduced)
 local duration=reduced and .43 or W.COURIER_REEL_TIME
 if elapsed>=duration then return cradle,true,1 end
 local lift=easeClaw(elapsed/duration)
 return contact:Lerp(cradle,lift),false,lift
end
function W.courierClawOffset(slot)
 if slot==1 then return 0,-1.14,0,0 end
 local side=slot%2==1 and -1 or 1
 return side*.98,-1.14,.86-math.floor((slot-1)/2)*1.72,side*.06
end
local function clawSpeed(t,duration)
 if t<=0 or t>=1 then return 0 end
 return 30*t*t*(1-t)^2/duration
end
function W.courierStroke(age)
 local descent=(age-W.COURIER_SCAN)/W.COURIER_LOWER
 local ascent=(age-W.COURIER_CONTACT)/W.COURIER_LIFT
 local lower=easeClaw(descent)
 local close=easeClaw((age-W.COURIER_SCAN-W.COURIER_LOWER)/W.COURIER_CLOSE)
 local lift=easeClaw(ascent)
 local lowerSpeed=clawSpeed(descent,W.COURIER_LOWER)
 return W.COURIER_CLEARANCE*(1-lower+lift),close,1-lower,
  W.COURIER_CLEARANCE*(clawSpeed(ascent,W.COURIER_LIFT)-lowerSpeed),-lowerSpeed
end
local function courierApproach(dock,offset,entryVelocity,contactVelocity,contactAcceleration,age,duration)
 local t=math.clamp(age/duration,0,1)
 local startTangent=entryVelocity*duration
 local remaining=-offset-startTangent
 local tangentChange=contactVelocity*duration-startTangent
 local third=10*remaining-4*tangentChange
 local fourth=-15*remaining+7*tangentChange
 local fifth=6*remaining-3*tangentChange
 -- Blend entry into the bend over the last fraction of a second, so a
 -- distant pickup cannot magnify the contact acceleration across the route.
 local blendTime=math.min(.4,duration)
 local u=math.clamp((age-duration+blendTime)/blendTime,0,1)
 local shape=u^3*(1-u)^2
 local slope=u^2*(1-u)*(3-5*u)
 return dock+offset+startTangent*t+((fifth*t+fourth)*t+third)*t^3+contactAcceleration*(.5*blendTime^2*shape),
  (startTangent+((5*fifth*t+4*fourth)*t+3*third)*t^2)/duration+contactAcceleration*(.5*blendTime*slope)
end
function W.courierApproachTime(offset)
 local distance=Vector3.new(offset.X,0,offset.Z).Magnitude
 return math.max(.7,distance/14+.22,math.abs(offset.Y)/16+.22)
end
function W.courierReturnTurn(dock,yaw,depot)
 local forward=Vector3.new(-math.sin(yaw),0,-math.cos(yaw))
 local lateral=Vector3.new(-forward.Z,0,forward.X)
 local delta=depot-dock
 local radius=W.COURIER_TURN_RADIUS
 local best=nil
 -- Find where the return circle is tangent to the line to the counter.
 -- Either side can turn back, so use the shorter arc.
 for _,side in ipairs({1,-1}) do
  local along=delta:Dot(forward)
  local across=radius-side*delta:Dot(lateral)
  local distance=math.sqrt(along*along+across*across)
  if distance>=radius then
   local angle=math.atan2(along,across)-math.acos(radius/distance)
   local sweep=(angle+1e-7)%(2*math.pi)
   if not best or sweep<math.abs(best) then best=side*sweep end
  end
 end
 return best or 0
end
function W.courierTurnTime(turn)
 return math.abs(turn)*W.COURIER_TURN_RADIUS/W.COURIER_SWEEP_SPEED
end
function W.courierReturnDuration(turn)
 return math.max(1.1,W.courierTurnTime(turn)+courierTurnRelease)
end
local function courierPlanar(yaw,turn,travel)
 local forward=Vector3.new(-math.sin(yaw),0,-math.cos(yaw))
 local side=Vector3.new(-forward.Z,0,forward.X)*(turn<0 and -1 or 1)
 local speed=W.COURIER_SWEEP_SPEED
 local radius=W.COURIER_TURN_RADIUS
 local turningTime=W.courierTurnTime(turn)
 local angle=math.min(math.abs(turn),travel*speed/radius)
 local tangent=(forward*math.cos(angle)+side*math.sin(angle))*speed
 local arc=(forward*math.sin(angle)+side*(1-math.cos(angle)))*radius
 local straight=math.max(0,travel-turningTime)
 local position=arc+tangent*straight
 local velocity=tangent
 local bend=turningTime>0 and (side*math.cos(angle)-forward*math.sin(angle))*(speed^2/radius) or Vector3.zero
 if turningTime>0 and straight>0 and straight<courierTurnRelease then
  -- Release the centripetal acceleration into the exit tangent. Position
  -- and velocity rejoin the tangent with no remaining lateral acceleration.
  local u=straight/courierTurnRelease
  position+=bend*(.5*straight^2*(1-u)^3)
  velocity+=bend*(.5*straight*(1-u)^2*(2-5*u))
 end
 return position,velocity,bend
end
function W.courierSwoop(dock,yaw,offset,entryVelocity,age,approachTime,turn)
 approachTime=approachTime or W.COURIER_CONTACT
 turn=turn or 0
 local riseTime=.72
 local travel=math.max(0,age-approachTime)
 local planar,tangent,bend=courierPlanar(yaw,turn,travel)
 if age<approachTime then
  local lift=Vector3.yAxis*(2*W.COURIER_SWEEP_RISE/riseTime^2)
  return courierApproach(dock,offset,entryVelocity,tangent,bend+lift,age,approachTime)
 end
 local rise=math.exp(-(travel/riseTime)^2)
 local height=W.COURIER_SWEEP_RISE*(1-rise)
 local climb=2*W.COURIER_SWEEP_RISE*travel*rise/riseTime^2
 return dock+planar+Vector3.yAxis*height,tangent+Vector3.yAxis*climb
end
function W.clawSuspension(angles,spin,acceleration,loaded,dt)
 local elapsed=math.clamp(dt,0,.1);local steps=math.max(1,math.ceil(elapsed*120));local h=elapsed/steps
 local inertia=loaded and 1.45 or 1
 local drive=Vector3.new(math.clamp(acceleration.Z,-42,42),0,-math.clamp(acceleration.X,-42,42))*.32
 for _=1,steps do
  spin+=(drive-angles*65-spin*8)*(h/inertia)
  angles+=spin*h
  if angles.Magnitude>.42 then angles=angles.Unit*.42 end
 end
 return angles,spin
end
W.ROCK_SIZE={2.16,1.28,1.94}
W.RAW_CRYSTAL_REFLECTANCE=.30
W.BLOCK_SIZE={1.45,.90,1.22}
W.COMPACTOR_BATCH=2
W.COMPACTOR_REACH=22
W.COMPACTOR_PAIR_WINDOW=6
W.COMPACTOR_ARRIVAL_TIME=8
W.GRAPPLE_MARK=.28
W.GRAPPLE_CAST=.24
W.GRAPPLE_REEL=.66
W.PRESS_DURATION=2.2
W.PRESS_CONTACT=.43
W.PRESS_RECOVER=.38
function W.grapplePull(origin,socket,progress)
 local t=math.clamp(progress,0,1)
 return origin:Lerp(socket,t*t*(3-2*t))+Vector3.new(0,math.sin(t*math.pi)*.5,0)
end
function W.emptierId(runId,slot) return runId..':emptier:'..slot end
-- New physical cargo occupies one slot per object. Keep legacy mineral keys
-- unchanged so existing bags and in-flight Emptier manifests retain value.
function W.cargoKey(material,quartz,pressed)
 assert(W.CRYSTAL_BY_MATERIAL[material] and quartz>=1 and quartz<=1000000 and quartz%1==0,'Invalid crystal cargo')
 return (pressed and 'Block:' or 'Rock:')..material..':'..quartz
end
local function legacyCrystalCargo(key)
 if type(key)~='string' then return nil end
 local form,material,digits=key:match('^(%a+):(%a+):(%d+)$')
 if (form~='Rock' and form~='Block') or not W.CRYSTAL_BY_MATERIAL[material] then return nil end
 local value=tonumber(digits)
 if not value or value<1 or value>1000000 or tostring(value)~=digits then return nil end
 return material,value,form=='Block'
end
-- Resource balances use hundredths, so a 7% stone reward never rounds away.
W.RESOURCE_ORDER={'Stone','Amber','Ruby','Quartz','Violet','Diamond','Cobalt','Emerald'}
W.RESOURCE_NAMES={Stone='Stone',Amber='Amber chips',Ruby='Ruby shards',Quartz='Quartz dust',Violet='Violet shards',Diamond='Diamond dust',Cobalt='Cobalt flakes',Emerald='Emerald shards'}
W.RESOURCE_COLORS={Stone={171,164,151},Amber={255,175,65},Ruby={245,91,128},Quartz={119,198,235},Violet={188,122,244},Diamond={178,232,241},Cobalt={88,150,235},Emerald={95,216,158}}
W.CRYSTAL_CHANCE=.12
W.PITY_PERCENT=7
function W.resourceKey(material) return material:gsub('^Run','') end
-- These flags match Mining.ROCK_MODIFIERS. Only payout-relevant effects
-- appear as a second arithmetic beat, while the full mask keeps the look.
local payoutMods={
 {bit=2,name='Charged',cash=.15}, {bit=4,name='Frosted',dust=.30},
 {bit=8,name='Big',cash=.10}, {bit=1,name='Massive',cash=.20}, {bit=16,name='Titan',cash=.35},
 -- Weather marks, one per front (Weather.KINDS). The fronts that can hurt
 -- you out of the shelter pay the most; the calm ones a little.
 {bit=32,name='Windswept',cash=.60,weather='dust',color={238,168,104}},
 {bit=64,name='Ionized',cash=.40,weather='ion',color={176,164,255}},
 {bit=128,name='Ashen',cash=.25,weather='ash',color={214,196,182}},
 {bit=256,name='Rimed',cash=.25,weather='rime',color={160,222,255}},
 {bit=512,name='Aurora',cash=.35,weather='aurora',color={118,248,196}},
 -- Gem traits (DigCube.rollGem): a clear stone and a rainbow one.
 {bit=1024,name='Flawless',cash=1},
 {bit=2048,name='Prismatic',cash=2},
}
W.PAYOUT_MODS=payoutMods
-- Every modifier bit together (masks and bonus masks are checked against it).
W.MASK_MAX=4095
-- Front id (Weather.KINDS key) -> its payout modifier.
W.WEATHER_MODS={}
W.WEATHER_BITS=0
for _,mod in ipairs(payoutMods) do if mod.weather then W.WEATHER_MODS[mod.weather]=mod;W.WEATHER_BITS=bit32.bor(W.WEATHER_BITS,mod.bit) end end
function W.weatherBit(kind) local mod=kind and W.WEATHER_MODS[kind];return mod and mod.bit or 0 end
-- What a profile's bag would sell for now, and its units grouped by the
-- weather mark they carry (plain first, then marks by bit) for the HUD.
function W.bagLoad(profile)
 local worth,plain,marked=0,0,{}
 local cargo=profile and profile.run and profile.run.cargo or {}
 for key,count in pairs(cargo) do
  local item=type(count)=='number' and W.saleItem(key)
  if item then
   worth+=item.cash*count
   local mark=nil
   for _,mod in ipairs(payoutMods) do
    if mod.weather and bit32.btest(item.bonusMask or 0,mod.bit) then mark=mod;break end
   end
   if mark then
    marked[mark.name]=marked[mark.name] or {units=0,color=Color3.fromRGB(table.unpack(mark.color)),order=mark.bit}
    marked[mark.name].units+=count
   else plain+=count end
  end
 end
 local groups={{units=plain,order=0}}
 for _,group in pairs(marked) do table.insert(groups,group) end
 table.sort(groups,function(a,b) return a.order<b.order end)
 return worth,groups
end
local function payoutBonus(base,dust,mask)
 local moneyRate,dustRate=0,0
 for _,mod in ipairs(payoutMods) do
  if bit32.btest(mask,mod.bit) then moneyRate+=mod.cash or 0;dustRate+=mod.dust or 0 end
 end
 local money=moneyRate>0 and math.max(1,math.floor(base*moneyRate+.5)) or 0
 local material=dustRate>0 and math.max(1,math.floor(dust*dustRate+.5)) or 0
 return math.min(money,1000000-base),math.min(material,1000000-dust)
end
function W.saleCargo(material,value,stone,resource,stoneUnits,mask,cut,cashBonus,dustBonus,bonusMask)
 assert(W.CRYSTAL_BY_MATERIAL[material] and value>=1 and value<=1000000 and value%1==0)
 assert(resource>=1 and resource<=1000000 and resource%1==0 and stoneUnits>=0 and stoneUnits<=1000000 and stoneUnits%1==0)
 local key=(stone and 'Stone:' or 'Gem:')..material..':'..value..':'..resource..':'..stoneUnits
 if not mask and not cut then return key end
 mask=mask or 0;cut=cut or 'Original'
 assert(mask>=0 and mask<=W.MASK_MAX and mask%1==0 and #cut<=8 and cut:match('^%a+$'))
 if cashBonus==nil then cashBonus,dustBonus=payoutBonus(value,resource,mask) end
 assert(cashBonus>=0 and cashBonus%1==0 and value+cashBonus<=1000000)
 assert(dustBonus>=0 and dustBonus%1==0 and resource+dustBonus<=1000000)
 local cargo=key..':'..mask..':'..cut..':'..cashBonus..':'..dustBonus
 if bonusMask then
  assert(bonusMask>=0 and bonusMask<=W.MASK_MAX and bonusMask%1==0)
  cargo..=':M'..bonusMask
 end
 return cargo
end
function W.crystalCargo(key)
 if type(key)~='string' then return nil end
 local cargo,bonusMask=key:match('^(.-):M(%d+)$')
 local form,material,cash,dust,stone,mask,cut,cashBonus,dustBonus=(cargo or key):match('^(%a+):(%a+):(%d+):(%d+):(%d+):(%d+):(%a+):(%d+):(%d+)$')
 if not form then form,material,cash,dust,stone=key:match('^(%a+):(%a+):(%d+):(%d+):(%d+)$') end
 if form=='Stone' or form=='Gem' then
  cash,dust,stone=tonumber(cash),tonumber(dust),tonumber(stone)
  mask,cashBonus,dustBonus=tonumber(mask) or 0,tonumber(cashBonus) or 0,tonumber(dustBonus) or 0
  bonusMask=tonumber(bonusMask) or mask
  if W.CRYSTAL_BY_MATERIAL[material] and cash and cash>=1 and cash+cashBonus<=1000000 and dust>=1 and dust+dustBonus<=1000000
   and stone<=1000000 and mask<=W.MASK_MAX and bonusMask<=W.MASK_MAX and (not cut or #cut<=8) then
   return material,cash+cashBonus,false,form=='Stone',dust+dustBonus,stone,mask,cut,cashBonus,dustBonus,bonusMask
  end
  return nil
 end
 return legacyCrystalCargo(key)
end
function W.saleItem(key)
 local material,cash,pressed,stone,dust,stoneUnits,mask,cut,cashBonus,dustBonus,bonusMask=W.crystalCargo(key)
 material=material or key
 local tier=W.CRYSTAL_BY_MATERIAL[material]
 if not tier then return nil end
 local resource=W.resourceKey(material)
 local rank=1;for i,t in ipairs(W.CRYSTAL_TIERS) do if t.material==material then rank=i;break end end
 local cashMods,dustMods={},{}
 for _,mod in ipairs(payoutMods) do
  if bit32.btest(bonusMask or 0,mod.bit) then
   if mod.cash then cashMods[#cashMods+1]=mod.name end
   if mod.dust then dustMods[#dustMods+1]=mod.name end
  end
 end
 return {key=key,material=material,cash=cash or tier.value,stone=stone==true,resource=resource,
  dust=dust or 100,stoneUnits=stoneUnits or 0,rank=stone and rank or 10+rank,
  name=stone and (tier.name..' rock') or tier.name,color=W.RESOURCE_COLORS[resource] or W.RESOURCE_COLORS.Stone,
  pressed=pressed,mask=mask or 0,cut=cut,bonusMask=bonusMask or 0,cashBonus=cashBonus or 0,dustBonus=dustBonus or 0,
  cashMods=table.concat(cashMods,' + '),dustMods=table.concat(dustMods,' + ')}
end
function W.starterCargo(seed)
 local bag={}
 local state=seed%2147483646+1
 local function roll(n) state=state*16807%2147483647;return state%n+1 end
 local cuts={'Crown','Oblique','Spear'}
 local maskOptions={0,0,1,2,4,6,10}
 for i=1,6 do
  local material=roll(4)==1 and 'RunRuby' or 'Amber'
  local gem=i==6 and roll(3)==1
  if gem then material='Amber' end
  local mask=i==1 and (roll(2)==1 and 2 or 4) or maskOptions[roll(#maskOptions)]
  local cut=gem and 'Original' or cuts[roll(#cuts)]
  local mass=roll(2)
  local key=W.saleCargo(material,gem and 5 or (material=='Amber' and 1 or 2),not gem,
   mass*(gem and 100 or W.PITY_PERCENT),gem and 0 or mass*100,mask,cut)
  bag[key]=(bag[key] or 0)+1
 end
 return bag
end
W.TIERS={'Common','Rare','Epic','Legendary'}
W.CATALOG={
 {id='Q_POWER',title='Power Cell',scope='Fleet',category='mining',tier=1,max=6,step={mining=.5},color={246,113,93},icon='mining'},
 {id='Q_IGNITION',title='Quick Ignition',scope='Fleet',category='startup',tier=1,max=6,step={startup=1},color={69,190,244},icon='startup'},
 {id='Q_CARGO',title='Deep Pockets',scope='Player',category='cargo',tier=1,max=4,step={capacity=.5},color={255,190,65},icon='cargo'},
 {id='Q_BATTERY',title='Battery Cell',scope='Fleet',category='flight',tier=1,max=4,step={battery=100},color={118,215,112},icon='startup'},
 {id='Q_YIELD',title='Quartz Polisher',scope='Fleet',category='cargo',tier=2,max=4,step={yield=.25},color={188,119,245},icon='crystal'},
 {id='Q_SCANNER',title='Route Runner',scope='Fleet',category='flight',tier=2,max=5,step={speed=.4},once={plotAuto=1},color={78,211,145},icon='flight',sideFields=true},
 {id='Q_SPLIT',title='Prism Relay',scope='Fleet',category='mining',tier=2,max=4,step={fork=.1},once={forkRange=6},color={57,210,222},icon='relay'},
 {id='Q_THRUST',title='Thrusters',scope='Fleet',category='flight',tier=1,max=5,step={speed=.4},color={83,168,239},icon='flight'},
 {id='Q_HOT_START',title='Hot Start',scope='Fleet',category='startup',tier=3,max=3,step={startup=2,mining=.25},color={248,144,75},icon='startup'},
 {id='Q_CARGO_LOOP',title='Cargo Loop',scope='Fleet',category='cargo',tier=3,max=3,step={capacity=.5,yield=.125},color={236,173,63},icon='cargo'},
 {id='Q_PRISM_DRIVE',title='Prism Drive',scope='Fleet',category='mining',tier=3,max=3,step={fork=.1,speed=.3},once={forkRange=6},color={75,179,230},icon='relay'},
 {id='Q_OVERDRIVE',title='Overdrive Core',scope='Fleet',category='mining',tier=4,max=3,step={mining=1,startup=2},color={250,109,81},icon='mining'},
 {id='Q_PRISM_CORE',title='Prismatic Core',scope='Fleet',category='mining',tier=4,max=2,step={fork=.2,yield=.25},once={forkRange=6},color={115,132,248},icon='relay'},
 {id='Q_AUTONOMOUS',title='Autonomous Fleet',scope='Fleet',category='flight',tier=4,max=2,step={speed=.75,capacity=.5},once={plotAuto=1},color={81,204,157},icon='fleet',sideFields=true},
 {id='Q_TWIN_BEAM',title='Twin Beam',scope='Fleet',category='mining',tier=2,max=2,step={fork=.2},once={forkRange=6},color={57,210,222},icon='relay',crystalRun=true},
 {id='Q_DEEP_DRILL',title='Deep Drill',scope='Fleet',category='mining',tier=2,max=3,step={deepCut=.6},color={246,113,93},icon='mining',crystalRun=true},
 {id='Q_ORE_MAGNET',title='Ore Magnet',scope='Player',category='cargo',tier=2,max=3,step={magnetRange=12},color={255,190,65},icon='cargo',crystalRun=true},
 {id='Q_AFTERSHOCK',title='Aftershock',scope='Fleet',category='mining',tier=2,max=3,step={aftershock=.12},color={110,195,255},icon='relay',crystalRun=true},
 {id='Q_RECLAIM',title='Reclaim',scope='Fleet',category='flight',tier=1,max=3,step={reclaim=6},color={134,221,129},icon='startup',crystalRun=true},
 {id='Q_EARLY_DROP',title='Loose Seams',scope='Fleet',category='cargo',tier=1,max=2,step={earlyDrop=.25},color={255,190,65},icon='crystal',crystalRun=true},
 {id='Q_FIELD_CHARGE',title='Field Charger',scope='Player',category='flight',tier=3,max=2,step={fieldCharge=28},color={112,214,175},icon='startup',crystalRun=true},
 {id='Q_DOUBLE_BEAM',title='Double Beam',scope='Individual',category='mining',tier=2,max=1,step={doubleBeam=1},color={91,208,255},icon='relay',crystalRun=true,hardware=true},
 {id='Q_TURBO_ROTOR',title='Twin Thrusters',scope='Individual',category='flight',tier=2,max=1,step={twinThrusters=1},color={255,137,66},icon='flight',crystalRun=true,hardware=true},
 {id='Q_ORE_DUPLICATOR',title='Ore Duplicator',scope='Individual',category='cargo',tier=2,max=1,step={oreDuplicator=1},color={255,216,93},icon='crystal',crystalRun=true,hardware=true},
 {id='Q_COMPACTOR',title='Compactor Drone',scope='Player',category='cargo',tier=2,max=1,step={compactor=1},color={255,184,83},icon='cargo',crystalRun=true},
 {id='Q_BATCH_PRESS',title='Quick Press',scope='Player',category='cargo',tier=3,max=1,step={batchPress=1},color={255,216,93},icon='cargo',crystalRun=true},
 {id='Q_DENSER_PACK',title='Rapid Cycling',scope='Player',category='cargo',tier=3,max=1,step={denserPacking=2},color={255,216,93},icon='cargo',crystalRun=true},
 {id='Q_CARGO_RACK',title='Quick Turnaround',scope='Player',category='cargo',tier=2,max=2,step={cargoRack=1},color={255,190,65},icon='cargo',crystalRun=true},
 {id='Q_LIVE_WIRE',title='Live Wire',scope='Fleet',category='mining',tier=3,max=2,step={liveWire=.5},color={134,221,129},icon='mining',crystalRun=true},
 -- Dig Cube: bigger chunks per break (Wide Cutters). Every drone breaks off
 -- more rock per chunk, and a bigger chunk costs less work per stud.
 {id='Q_WIDE_CUT',title='Wide Cutters',scope='Fleet',category='mining',tier=1,max=3,step={cut=.35},color={160,150,255},icon='mining',dig=true},
 {id='Q_SHIFT_RELAY',title='Shift Relay',scope='Player',category='mining',tier=3,max=3,step={shiftRelay=12},color={255,200,110},icon='relay',crystalRun=true},
}
W.BY_ID={};for _,entry in ipairs(W.CATALOG) do W.BY_ID[entry.id]=entry end
W.FIRST_PACK={'Q_DOUBLE_BEAM','Q_EARLY_DROP','Q_AFTERSHOCK'}
W.LOOSE_SEAMS_TEXT='Ore drops mid-cut.\nLonger pickup reach.'
function W.shiftDescription(seconds)
 return 'Emptier sale primes your next cut.\n+50% damage for '..seconds..'s.'
end
function W.reclaimDescription(battery)
 return '+'..battery..' battery on breaks\nand new Violet or Emerald cracks.'
end
W.CRYSTAL_DRAFT={Q_POWER=true,Q_CARGO=true,Q_BATTERY=true,Q_DOUBLE_BEAM=true,Q_TURBO_ROTOR=true,Q_ORE_DUPLICATOR=true,
 Q_FIELD_CHARGE=true,Q_DEEP_DRILL=true,Q_ORE_MAGNET=true,Q_PRISM_DRIVE=true,Q_OVERDRIVE=true,Q_PRISM_CORE=true,
 Q_AFTERSHOCK=true,Q_EARLY_DROP=true,Q_RECLAIM=true,Q_DENSER_PACK=true,Q_CARGO_RACK=true,Q_LIVE_WIRE=true,Q_SHIFT_RELAY=true}
-- What a pack offers to someone digging in the Dig Cube (owner, Nov 22: the
-- loop was not fun). The field pool's first pack (Double Beam, Loose Seams,
-- Aftershock) and most of its cards change nothing in the dig, so a pack
-- bought there did nothing you could see. These all change digging: power,
-- warmup, bag size, flight, chunk size.
W.DIG_DRAFT={Q_POWER=true,Q_IGNITION=true,Q_CARGO=true,Q_THRUST=true,Q_WIDE_CUT=true,Q_HOT_START=true,Q_CARGO_LOOP=true,Q_OVERDRIVE=true}
W.DIG_FIRST_PACK={'Q_POWER','Q_WIDE_CUT','Q_CARGO'}
W.TRIGGER_CARDS={Q_DOUBLE_BEAM=true,Q_ORE_DUPLICATOR=true,Q_FIELD_CHARGE=true,Q_PRISM_DRIVE=true,Q_PRISM_CORE=true,
 Q_AFTERSHOCK=true,Q_EARLY_DROP=true,Q_RECLAIM=true,Q_COMPACTOR=true,Q_BATCH_PRESS=true,Q_DENSER_PACK=true,Q_CARGO_RACK=true,Q_LIVE_WIRE=true,Q_SHIFT_RELAY=true}
W.DEEP_CUT_HARDNESS=1.75
function W.effect(p,key,extra)
 local total=extra and (extra.effects[key] or 0) or 0
 for _,card in ipairs(p.run.cards) do total+=card.effects[key] or 0 end
 return total
end
function W.hasCompactor(p,extra)
 for _,d in ipairs(p.fleet) do if d.role=='Compactor' then return true end end
 return W.effect(p,'compactor',extra)>0
end
function W.pressDuration(p,extra) return W.PRESS_DURATION/(1+.3*W.effect(p,'batchPress',extra)+.2*W.effect(p,'denserPacking',extra)) end
function W.emptierBatch() return W.EMPTIER_BATCH end
function W.emptierCooldown(base,p,extra) return base/(1+.5*W.effect(p,'cargoRack',extra)) end
W.STAR_CATALOG={
 {id='vacuum',title='Vacuum Drone',description='Gathers loose ore and sends it to your bag.',cost=2,max=1,role='Vacuum',legacy=true},
 {id='cultivator',title='Crystal Planter',description='Replants empty spots under your pin.',cost=3,max=1,role='Dart',legacy=true},
 {id='autosell',title='Auto Sell',description='Sell a full backpack from the field',cost=6,max=1},
 {id='selector',title='Wider Selector',description='+4 studs to the square width',cost=2,max=3},
 {id='walk',title='Walking Speed',description='+2 studs per second on foot',cost=2,max=3},
 {id='charge',title='Quick Charge',description='+30% charge & depot flight',cost=3,max=3},
 {id='backpack',title='Backpack Lining',description='+10 cargo slots',cost=3,max=3},
}
W.STAR_BY_ID={};for _,entry in ipairs(W.STAR_CATALOG) do W.STAR_BY_ID[entry.id]=entry end
W.BATTERY=100
W.BATTERY_SEGMENT=25
W.PRESS_POWER_COST=50
function W.starLevel(p,id) return (p.run.starUpgrades or {})[id] or 0 end
function W.chargeSpeed(p) return 1+.3*W.starLevel(p,'charge') end
function W.starPrice(entry,level) return entry.cost+level end
-- A fresh selector is as wide as one authored Crystal Run plot.
function W.selectorWidth(p) return 30+4*W.starLevel(p,'selector') end
function W.owned(p)
 local result={}
 for _,c in ipairs(p.run.cards) do if c.workshop then table.insert(result,c) end end
 return result
end
function W.find(p,id,targetId)
 for _,c in ipairs(p.run.cards) do if c.workshop and c.cardId==id and c.targetDroneId==targetId then return c end end
 return nil
end
function W.isHardware(c)
 local entry=c.workshop and W.BY_ID[c.cardId]
 return type(entry)=='table' and entry.hardware==true
end
-- These physical parts fit the basic laser chassis only. Preview actors and
-- permanent specialists cannot take a paid part that their rig cannot use.
function W.fits(d)
 local role=d.role or d.type
 return role=='Striker' or role=='Blue'
end
function W.targets(p,c)
 local result={}
 if W.isHardware(c) then
  for _,d in ipairs(p.fleet) do
   if W.fits(d) and not W.find(p,c.cardId,d.id) then table.insert(result,d) end
  end
 end
 return result
end
function W.price(p) return math.min(1e12,math.floor(W.PACK_BASE*W.PACK_GROWTH^math.min(p.run.packIndex,84)+.5)) end
function W.levelCost(c) return math.floor(c.levelCost*c.levelGrowth^(c.level-1)+.5) end
function W.effects(c,level)
 local effects={}
 for k,v in pairs(c.step) do effects[k]=v*level end
 for k,v in pairs(c.once or {}) do effects[k]=v end
 return effects
end
function W.card(entry,tier,ownedCount)
 local before=ownedCount or 0
 local c={cardId=entry.id,title=entry.title,scope=entry.scope,category=entry.category,workshop=true,
  level=1,stackVersion=2,upgradeTier=entry.tier,maxLevel=entry.max,step=table.clone(entry.step),once=table.clone(entry.once or {}),
  levelCost=W.LEVEL_COST,levelGrowth=W.LEVEL_GROWTH,rarity=W.TIERS[entry.tier],packTier=tier,expires='This run'}
 if ownedCount~=nil then c.stackBefore=before end
 c.effects=W.effects(c,c.level)
 c.description='Adds '..c.level..' stack'..(c.level==1 and '' or 's')..'. Duplicates combine.'
 c.headline=before>0 and (before..'× → '..(before+c.level)..'×') or ((before+c.level)..'× NEW UPGRADE')
 c.purpose='Collect upgrades and stack their effects';c.tradeoff='No equipment slots'
 c.stackText=(before+c.level)..'× · This run'
 return c
end
function W.validate(c)
 if not c.workshop then return true end
 local entry=W.BY_ID[c.cardId]
 if not entry or c.workshop~=true or c.scope~=entry.scope or type(c.level)~='number' or c.level%1~=0
  or c.level<1 or c.level>entry.max or c.maxLevel~=entry.max or c.levelCost~=W.LEVEL_COST or c.levelGrowth~=W.LEVEL_GROWTH
  or type(c.step)~='table' or type(c.once)~='table' or type(c.effects)~='table'
  or type(c.packTier)~='number' or c.packTier%1~=0 or c.packTier<1 or c.packTier>4 then return false end
 if c.stackVersion==2 then
  if c.upgradeTier~=entry.tier or c.rarity~=W.TIERS[entry.tier] then return false end
 elseif c.stackVersion~=nil or c.rarity~=W.TIERS[c.packTier] then return false end
 if c.stackBefore~=nil and (type(c.stackBefore)~='number' or c.stackBefore%1~=0 or c.stackBefore<0
  or c.stackBefore>=entry.max or c.level~=(c.stackVersion==2 and 1 or math.min(c.packTier,entry.max-c.stackBefore))) then return false end
 local function same(a,b)
  for k,v in pairs(a) do if b[k]~=v then return false end end
  for k,v in pairs(b) do if a[k]~=v then return false end end
  return true
 end
 return same(c.step,entry.step) and same(c.once,entry.once or {}) and same(c.effects,W.effects(c,c.level))
end
return W
