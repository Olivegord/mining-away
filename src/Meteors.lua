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
-- NEAR studs from them. Its star shows SKY studs up the slanting line it
-- will come down (Sky: the unit direction up that line, low over the
-- horizon and off to one side of that player, so it crosses their sky) and
-- flickers there for GLINT seconds; then it flies down that line for FALL
-- seconds, starting from rest, fast far off and slow near the ground (SPEED), and
-- lands at an angle (owner, Dec 7: "there is no time for a player to chase
-- a meteor down! make it so that while they keep they far in the sky
-- effect, once they get close enough they streak across teh sky, not
-- straight down and land at an angle"). Where it lands:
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
-- (Owner, Dec 8: "comets should be rarer": about half as often. They were 90 to 170.)
M.EVERY={210,360} -- seconds between meteors on a server
M.FIRST={40,80} -- seconds to the first one once someone is out in the field
M.NEAR={70,150} -- studs from the player it is aimed at (a run to get there)
M.LEAD=1.6 -- seconds of warning before the star shows (its chunks are built meanwhile)
M.GLINT=2.4 -- seconds the star flickers in place before it starts to move
M.SKY=2000 -- studs up its line the star is (drawn near: MeteorView), the length of its flight
M.TILT={2.2,4.0} -- studs sideways per stud down: it comes in 24 to 14 degrees above the horizon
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
-- The meteor shower (owner, Dec 9: "work on events for metiorites"): a
-- server event on a clock, like Bee Swarm's Mondo Chick. About every
-- SHOWER.every seconds (the first SHOWER.first after someone is out in the
-- field) the sky starts to tell it WARN seconds ahead; then for LAST
-- seconds a meteor comes down every GAP seconds, each aimed near one of the
-- players out in the field, with the rare kinds far likelier (`weights`, by
-- KINDS order: a Nebula a third likelier, a Comet three times). The
-- single meteors wait while it runs. Server scene.meteorStep.
-- Nothing announces it (owner, Dec 10: "dont do warnings for anthing like
-- metoer shower, instead it should be enviromental story telling"): no
-- notice, no words. Shooting stars begin to cross the sky far off, now and
-- then and then more and more, all out of one point of it, the shower's
-- radiant, until the first ones come down (MeteorView:stepSky, workspace
-- MeteorShower: 'start|end'). When it ends they thin out and stop.
M.SHOWER={every={900,1260},first={240,420},warn=30,last=90,gap={6,9},weights={46,30,24}}
-- A weighted pick of a kind from u in [0,1) (`weights`: by KINDS order;
-- each kind's own weight when nil).
function M.pick(u,weights)
 local total=0
 for i,k in ipairs(M.KINDS) do total+=weights and weights[i] or k.weight end
 local t=u*total
 for i,k in ipairs(M.KINDS) do
  t-=weights and weights[i] or k.weight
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
-- Its speed (owner, Dec 8: "be more visible and probably fly much slower
-- when they get close so you can see them"). Set by how far it still has
-- to go: from rest it speeds up over SPEED.ramp seconds to SPEED.cruise
-- studs a second; over the last SPEED.near studs it slows to SPEED.land, so
-- the part of the streak near you is slow enough to watch and follow; in
-- the last SPEED.dive studs it drops at SPEED.dive_speed into the slam.
-- (Dec 7 to Dec 8 it went faster and faster all the way, 7 seconds in all,
-- about 370 studs a second at the ground.) FALL is how long that takes and
-- flown(u) how far along it is at u of FALL: worked out once here from the
-- same numbers on the server and every client.
M.SPEED={ramp=1.4,cruise=320,near=520,land=38,dive=30,dive_speed=140}
local FLOWN={}
local FLOWN_DT=1/120
do
 local S=M.SPEED
 local function smooth(t) t=math.clamp(t,0,1);return t*t*(3-2*t) end
 local t,d=0,0
 FLOWN[1]=0
 while d<M.SKY do
  local left=M.SKY-d
  local v=math.min(math.max(2,S.cruise*smooth(t/S.ramp)),S.land+(S.cruise-S.land)*smooth(left/S.near))
  if left<S.dive then v=math.max(v,S.land+(S.dive_speed-S.land)*(1-left/S.dive)) end
  d+=v*FLOWN_DT;t+=FLOWN_DT
  FLOWN[#FLOWN+1]=math.min(1,d/M.SKY)
 end
 M.FALL=t -- seconds it flies, from the star to the ground (about 10)
end
-- How far along its flight it is at u (0..1 of FALL).
function M.flown(u)
 u=math.clamp(u,0,1)
 local f=u*(#FLOWN-1)
 local i=math.floor(f)
 if i>=#FLOWN-1 then return 1 end
 local a=FLOWN[i+1]
 return a+(FLOWN[i+2]-a)*(f-i)
end
return M
