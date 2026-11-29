--!strict
-- Ore modifiers rolled while pulling a geode (owner, Nov 28: "the three
-- pauses are also when the modifiers are applied. after each break there is
-- a ui that appears that is all the modifiers in a clippped carasol ... as
-- soon as the modifier lands, you also have text beneath it that says the
-- odds ... each modifier should have a shorthand ui icon for it, and the
-- final odds of the ore too").
--
-- The modifiers are the economy's own (Workshop payout modifiers: one bit
-- of the ore's mask each, priced by Workshop.saleCargo), so a rolled ore
-- sells through the bag like any gem. Each has a weight here; one roll picks
-- one modifier the ore does not have yet. Odds are shown the way the RNG
-- chart games show them (Sol's RNG, Slime RNG, Throw a Seed): "1 in N", N
-- from the real chance of that roll. The ore's final odds multiply them.
--
-- Pure and shared: the server rolls (Config.OreMods), the clients draw the
-- carousel, the icons and the effects (GemNodeView, PickupView).
local M={}
-- bit, name, short (the icon's two letters), colour, weight, fx (the look
-- OreModFX gives it). (Nov 28, vivid: twelve strong colours round the wheel,
-- no two alike; they were pastels that blurred together on the carousel.)
M.LIST={
 {bit=2,name='Charged',short='Ch',color={255,214,0},weight=30,fx='spark'},
 {bit=8,name='Big',short='Bg',color={255,156,40},weight=26,fx='heavy'},
 {bit=4,name='Frosted',short='Fr',color={110,200,255},weight=22,fx='frost'},
 {bit=128,name='Ashen',short='As',color={112,104,128},weight=14,fx='ash'},
 {bit=256,name='Rimed',short='Ri',color={0,222,214},weight=13,fx='rime'},
 {bit=1,name='Massive',short='Ms',color={255,100,44},weight=11,fx='heavy'},
 {bit=64,name='Ionized',short='Io',color={140,96,255},weight=8,fx='ion'},
 {bit=512,name='Aurora',short='Au',color={40,230,140},weight=6,fx='aurora'},
 {bit=16,name='Titan',short='Ti',color={240,48,88},weight=5,fx='heavy'},
 {bit=32,name='Windswept',short='Wi',color={170,236,60},weight=4,fx='wind'},
 {bit=1024,name='Flawless',short='Fl',color={246,250,255},weight=2,fx='flawless'},
 {bit=2048,name='Prismatic',short='Pr',color={255,80,200},weight=.6,fx='prism'},
}
-- Rarity tiers for "1 in N" (the chart games colour the odds by tier: Fish
-- It's "1 in 100" green, "1 in 300" blue; the rarest a rainbow). The same
-- colours wherever odds show: the carousel, the ore's label.
M.TIERS={
 {below=8,name='Common',color={255,255,255}},
 {below=25,name='Uncommon',color={96,232,110}},
 {below=80,name='Rare',color={76,182,255}},
 {below=250,name='Epic',color={184,110,255}},
 {below=1000,name='Legendary',color={255,196,56}},
 {below=10000,name='Mythic',color={255,92,196}},
 {below=math.huge,name='Secret',color={255,255,255},rainbow=true},
}
function M.tier(n: number): any
 for _,t in ipairs(M.TIERS) do if n<t.below then return t end end
 return M.TIERS[#M.TIERS]
end
function M.tierColor(n: number): (Color3,boolean)
 local t=M.tier(n)
 return Color3.fromRGB(t.color[1],t.color[2],t.color[3]),t.rainbow==true
end
M.BY_BIT={}
for i,m in ipairs(M.LIST) do m.index=i;M.BY_BIT[m.bit]=m end
-- How many breaks a pull can have at most, and how long each break's
-- carousel spins (each one a little longer: "each consectutive break this
-- ui effect lasts a little longer"), then holds on the result.
M.MAX_BREAKS=6
M.SPIN={first=1.1,step=.35}
M.HOLD=1.05
function M.spinTime(breakNumber: number): number
 return M.SPIN.first+M.SPIN.step*math.max(0,breakNumber-1)
end
-- The whole pause a break holds the pull for (spin, hold, a beat).
function M.pauseTime(breakNumber: number): number
 return M.spinTime(breakNumber)+M.HOLD+.35
end
-- Weight of `m` at `luck` (1 plain; a perfect round 2): luck favours the
-- rare ones (it scales a weight by luck^rarity, rarity 0 common .. 1 rarest).
local function rarity(m: any): number
 return math.clamp(1-math.log(m.weight)/math.log(30),0,1.6)
end
function M.weightOf(m: any,luck: number): number
 return m.weight*(math.max(1,luck)^rarity(m))
end
-- The chance of each modifier the ore could still get (not in `mask`).
function M.chances(mask: number,luck: number): {[number]: number}
 local total=0
 for _,m in ipairs(M.LIST) do if not bit32.btest(mask,m.bit) then total+=M.weightOf(m,luck) end end
 local out={}
 if total<=0 then return out end
 for _,m in ipairs(M.LIST) do if not bit32.btest(mask,m.bit) then out[m.bit]=M.weightOf(m,luck)/total end end
 return out
end
-- One roll: the modifier's bit and its chance, or nil when it has them all.
function M.roll(random: () -> number,mask: number,luck: number): (number?,number)
 local chances=M.chances(mask,luck)
 local u=random()
 local last,lastP=nil,0
 for _,m in ipairs(M.LIST) do
  local p=chances[m.bit]
  if p then
   last,lastP=m.bit,p
   if u<p then return m.bit,p end
   u-=p
  end
 end
 return last,lastP
end
-- "1 in N" for a chance (N rounded; never below 1).
function M.oneIn(p: number): number
 if p<=0 then return 0 end
 return math.max(1,math.floor(1/p+.5))
end
local function commas(n: number): string
 local s=tostring(math.floor(n))
 local out=s:reverse():gsub('(%d%d%d)','%1,'):reverse()
 return (out:gsub('^,',''))
end
function M.oddsText(n: number): string
 if n<=1 then return '1 in 1' end
 return '1 in '..commas(n)
end
-- A list of bits (rolled in order) from its text form ("2,1024").
function M.parse(text: any): {number}
 local out={}
 if type(text)=='string' then for n in text:gmatch('%d+') do table.insert(out,tonumber(n) :: number) end end
 return out
end
function M.maskOf(bits: {number}): number
 local mask=0
 for _,b in ipairs(bits) do mask=bit32.bor(mask,b) end
 return mask
end
-- The modifiers of a mask, rarest last (for icons and effects).
function M.ofMask(mask: number): {any}
 local out={}
 for _,m in ipairs(M.LIST) do if bit32.btest(mask,m.bit) then table.insert(out,m) end end
 return out
end
-- How much bigger the size modifiers draw a geode and its ore (owner, Nov
-- 28: "size modifiers should change the size of the rock"): they multiply,
-- up to SIZE_MAX.
M.SIZE={[8]=1.2,[1]=1.4,[16]=1.65} -- Big, Massive, Titan
M.SIZE_MAX=2.2
function M.sizeOf(mask: number): number
 local s=1
 for bit,k in pairs(M.SIZE) do if bit32.btest(mask,bit) then s*=k end end
 return math.min(s,M.SIZE_MAX)
end
function M.color(m: any): Color3
 return Color3.fromRGB(m.color[1],m.color[2],m.color[3])
end

return M
