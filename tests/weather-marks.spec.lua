-- Weather marks (owner, Nov 25: "modifiers from weather"): each front puts
-- its payout modifier on ore, the key carries it to the sale, the HUD can
-- read the bag's worth and marks.
local P=require('../src/Profile')
local W=require('../src/Workshop')
local Weather=require('../src/Weather')
local Mining=require('../src/Mining')
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b)) end

-- One mark per front, bits above the old five, all in the payout list.
local seen={}
for kind in pairs(Weather.KINDS) do
 local mod=assert(W.WEATHER_MODS[kind],'no mark for '..kind)
 assert(mod.bit>=32 and mod.bit<=W.MASK_MAX and mod.cash>0 and #mod.color==3)
 assert(not seen[mod.bit]);seen[mod.bit]=true
 eq(W.weatherBit(kind),mod.bit)
 eq(Mining.ROCK_MODIFIERS[mod.name],mod.bit)
 assert(bit32.btest(W.WEATHER_BITS,mod.bit))
end
eq(W.weatherBit(nil),0);eq(W.weatherBit('nope'),0)
-- The fronts that hurt pay the most.
assert(W.WEATHER_MODS.dust.cash>W.WEATHER_MODS.ash.cash and W.WEATHER_MODS.ion.cash>W.WEATHER_MODS.rime.cash)

-- A marked rock and gem: the bonus is in the key and in the sale item.
local ion=W.WEATHER_MODS.ion
local rock=W.saleCargo('RunRuby',10,true,7,150,ion.bit,'Original')
local item=assert(W.saleItem(rock))
eq(item.cashBonus,math.floor(10*ion.cash+.5));eq(item.cash,10+item.cashBonus);eq(item.cashMods,'Ionized');eq(item.bonusMask,ion.bit)
assert(P.validCargoKey==nil or P.validCargoKey(rock))
-- Two fronts stack (each adds its rate to the base).
local both=bit32.bor(W.WEATHER_MODS.dust.bit,W.WEATHER_MODS.aurora.bit)
local gem=W.saleCargo('RunRuby',200,false,100,0,both,'Original')
local stacked=assert(W.saleItem(gem))
eq(stacked.cashBonus,math.floor(200*(W.WEATHER_MODS.dust.cash+W.WEATHER_MODS.aurora.cash)+.5))
assert(#gem<=64,'key too long for Profile: '..#gem)
-- Old keys still parse the same.
local plain=W.saleItem(W.saleCargo('RunRuby',20,true,7,100,6,'Crown'))
eq(plain.cashMods,'Charged');eq(plain.dustMods,'Frosted')

-- A profile holding marked cargo sells for the marked price.
local p=P.new(51,9)
p.run.cargo={[rock]=3,[gem]=1}
p=assert(P.migrate(p,51))
eq(p.run.cargo[rock],3);eq(p.run.cargo[gem],1)
local worth,groups=W.bagLoad(p)
eq(worth,item.cash*3+stacked.cash)
eq(groups[1].units,0) -- nothing plain
local units=0;for _,g in ipairs(groups) do units+=g.units end;eq(units,4)
local ok,sale=P.sell(p,{},'marked-sale',p.run.id);assert(ok)
eq(sale.quartz,worth)

-- The mark is taken from halfway up the build-up until it has half cleared.
local s={kind='ion',start=100,ending=200}
eq(Weather.mark(s,100),nil);eq(Weather.mark(s,100+Weather.RAMP*.25),nil)
eq(Weather.mark(s,100+Weather.RAMP*.6),'ion');eq(Weather.mark(s,150),'ion')
eq(Weather.mark(s,200+Weather.FADE*.3),'ion');eq(Weather.mark(s,200+Weather.FADE*.8),nil)
eq(Weather.mark(nil,150),nil);eq(Weather.mark({kind='nope',start=0,ending=1e9},5),nil)
return 'weather marks ok'
