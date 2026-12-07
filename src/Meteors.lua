-- Meteors (owner, Dec 6: "add meteors. they should fall from the sky. how it
-- should look is somewhere random in the sky a glint spawns (use the drone
-- mining lens flare ASSET not something custom) ... it flickers for a littel
-- bit, then a beam spawns there and it slams into the ground with many
-- layered particles and some new sounds and a flash and a blur effect. the
-- meteor landed! you can pick it up as an itme, and also the rock around it
-- is modified so it drops meteor dust"). Shared by the server (Server
-- scene.meteor*: when and where, the crater, the dust, the pickup) and the
-- client (MeteorView: the star, the fall, the impact, the chunks, the
-- marker). Bundled as Shops.Meteors on both sides. Pure data and maths: it
-- needs no other module.
--
-- One falls every EVERY seconds, aimed at a random player out in the field,
-- NEAR studs from them. Its star shows GLINT seconds early, high in the sky
-- along the line it will come down (Sky: the direction up that line), then
-- it falls in FALL seconds. Where it lands:
--  * the meteorite lies in the middle for LIFE seconds; each player picks it
--    up once by walking within PICKUP (Shops.ROCKS, kept by kind);
--  * the rock within ROCK studs is meteor rock for ROCK_LIFE seconds: every
--    pile of rubble dug out of it is meteor rubble, and vacuuming it gives
--    that kind's dust (`dust`, Shops.DUST) as well as the rock, perUnit for
--    each unit of the pile (and the Filters' bonus, Shops.dustBonus).
-- Three kinds (owner: "not all metors should look the same ... the best
-- meteor, when it hits splits a few cells into voronoi chunks ... launced
-- into zero gravity ... beams between random floating chunks that sizzle.
-- when you get close, they all fall and you can vacuum ... add one other
-- color with a similar cool effect"):
--  * Meteor (orange, most): a crater; its rock is blown out as rubble.
--  * Nebula (pink): the crater's rock is lifted into a slow ring round the
--    meteorite, chunks trailing pink light, until someone comes within WAKE;
--    then they are flung out and fall as rubble.
--  * Comet (blue, best): the crater's rock is split into Voronoi chunks and
--    launched into zero gravity with drag; they hang there, sparkling, blue
--    sizzling arcs jumping between them, until someone comes within WAKE;
--    then they all fall and can be vacuumed.
-- Every live one is marked on the map like the teleporters: the same star
-- and beam (SkyStation pad marker), in its own colour.
local M={}
M.KINDS={
 {id='Meteor',name='Meteor',dust=6,rock=1,color={255,120,48},hot={255,226,170},deep={120,36,12},weight=70,effect='crater',perUnit=3},
 {id='Nebula',name='Nebula Meteor',dust=7,rock=2,color={255,78,190},hot={255,214,244},deep={96,20,84},weight=22,effect='orbit',perUnit=4,units=36},
 {id='Comet',name='Comet',dust=8,rock=3,color={80,210,255},hot={226,250,255},deep={16,60,120},weight=8,effect='float',perUnit=5,units=44},
}
M.BY_ID={};for i,k in ipairs(M.KINDS) do k.index=i;M.BY_ID[k.id]=k end
M.EVERY={90,170} -- seconds between meteors on a server
M.FIRST={40,80} -- seconds to the first one once someone is out in the field
M.NEAR={34,72} -- studs from the player it is aimed at
M.LEAD=1.6 -- seconds of warning before the star shows (its chunks are built meanwhile)
M.GLINT=3.4 -- seconds the star flickers before it falls
M.FALL=1.0 -- seconds from the sky to the ground
M.SKY=2400 -- how far up its line the star seems to be (it is drawn near: MeteorView)
M.TILT={.35,.85} -- how far off straight down it comes in (sideways per unit down): a slant you can see
M.CRATER=7 -- studs: the crater (two layers at its heart, one at its rim)
M.ROCK=17 -- studs: the meteor rock round it
M.ROCK_LIFE=420 -- seconds the rock round it stays meteor rock
M.LIFE=240 -- seconds the meteorite lies there
M.PICKUP=7 -- studs: walk this close to take it
M.WAKE=20 -- studs: the held chunks (Nebula, Comet) fall when someone comes this close
M.HOLD_MAX=180 -- seconds they hang at most, then fall anyway
M.DROP=1.1 -- seconds the held chunks take to come down (their rubble is made then)
M.PILES=3 -- piles of held rubble for each player near when they fall
M.SHARERS=4 -- players near at most who share them
M.SHARE_RANGE=44 -- studs: who is near
M.MARK_SEEN=1200 -- studs: the marker beam is drawn this far
-- A weighted pick of a kind from u in [0,1).
function M.pick(u)
 local total=0
 for _,k in ipairs(M.KINDS) do total+=k.weight end
 local t=u*total
 for i,k in ipairs(M.KINDS) do
  t-=k.weight
  if t<0 then return i end
 end
 return 1
end
function M.color(kind,which)
 local k=M.KINDS[kind] or M.KINDS[1]
 local c=k[which or 'color']
 return Color3.fromRGB(c[1],c[2],c[3])
end
-- The rubble's tint: the rock's own colour drawn toward the meteor's.
M.TINT=.42
-- Dust for `units` of meteor rock (before the Filters).
function M.dustFor(kind,units)
 local k=M.KINDS[kind]
 return k and units*k.perUnit or 0
end
-- Where the star seems to be: `sky` is the unit direction from the landing
-- point up the line it comes down.
function M.skyDir(rx,rz,tilt)
 local d=Vector3.new(rx*tilt,1,rz*tilt)
 return d.Unit
end
return M
