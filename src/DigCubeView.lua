--!strict
-- Client effects for the Dig Cube. The rock itself is solid server geometry
-- (blocks carved by each broken piece's Voronoi cells, Roblox CSG), so this
-- view draws what happens on it:
--  * a chunk comes away in pieces (the server breaks its middle first, then
--    the rock around it). Each piece that breaks is cracked into rubble cut
--    from its real cells, which slumps into the hole, tips over and fades;
--    one pebble stays to collect and flies to its owner when credited
--  * each break plays the field rocks' break: frame pause, sounds, combo,
--    camera hit, sparks, shock ring, particle burst, tumbling pieces
--  * one ribbon beam per drone with chips and sparks where it touches
--  * a gem cell stays sealed (cracked, wiggling, glowing) until its owner
--    jumps on it; then it breaks with the gem burst. No on-screen text
--  * a dim lamp on the player down in the pit, the launch pad and tap-to-focus
--  * before each piece breaks it cracks in two stages, like the reference
--    rocks: it darkens under the beam, then pops loose (lifts, tilts, turns)
--    with its color back, a crack sound, chips and dust. No drawn lines
--  * every worker digs its own way (DigCube.STYLES): the op's role code picks
--    the piece's treatment while it is worked, its rubble and its break beat
--    (ROLE_FX below); the Lancer fires short pulse lasers (pulseShot)
-- Nothing here uses Neon.
-- The dig field (owner, Nov 23): the map is tiled into chunks. V.new makes
-- the field view: one chunk view (this same V, bound to one DigField holder)
-- per chunk within DigCube.FIELD.VIEW of the character, each building its
-- cube from the world seed over a few frames. The field routes each drone's
-- beam to its chunk (DigChunk) and owns taps and the pit lamp.
local DigCube=require('./DigCube')
-- The painted attacks live in RoleEffectView (bundled before this view).
local StrikeArt=RoleEffectView and RoleEffectView.StrikeArt or nil
local RockChunks=require('./RockChunks')
local DigVacuum=require('./DigVacuum')
DigVacuum.useDigCube(DigCube)
local GemTether=require('./GemTether')
RockChunks.wedges=DigCube.polyWedges
local ROCK,ROCK_VARIANT=DigCube.rockLook()
RockChunks.material=ROCK;RockChunks.variant=ROCK_VARIANT
local UIS=game:GetService('UserInputService')
local Players=game:GetService('Players')
local V={}
V.__index=V
V.DigCube=DigCube -- for views built beside the field (the ore spires)
local BEAM_CORE=Color3.fromRGB(255,250,235)
local HOT=Color3.fromRGB(222,128,62)
local GRAVITY=70

local function rgb(t: {number}) return Color3.fromRGB(t[1],t[2],t[3]) end

-- Statics shared with the client glue (Client.lua): a role's dig style and
-- its primary attack color (beam, projectile, flash, ring, belly glow).
V.PRIMARY={} :: {[string]:Color3}
function V.style(role: any): any
 return DigCube.style(type(role)=='string' and role or nil)
end
function V.primaryColor(role: any): Color3
 local style=V.style(role)
 local color=V.PRIMARY[style.code]
 if not color then color=rgb(style.color);V.PRIMARY[style.code]=color end
 return color
end

-- Per-role client treatment, by style code (spec §4.3, §4.4, §12):
--  proxy: the piece while it is worked. tone/cap: shade toward tone up to cap,
--   by `within` the crack step (default), the charge (src='progress') or its
--   last 30% (src='late'); slam/pulse: a jolt down on each hit; tremble,
--   jitter, vibrate: shakes; lift: extra rise with progress; ball: a growing
--   bubble; halves: the final piece slides apart; flat: no tilt or turn;
--   compress: shrinks toward the pivot; light: a heat glow; ice: Ice from there.
--  carve: historical (B, N, P, A carved ahead first); every role's piece is
--   carved ahead now, grown to cover the cut over a static collision copy.
--  mesh: what the RockChunks piece does (animated parts) (V:stepMesh): ripple={amp,len,speed
--   (negative runs inward),square,glow,beat} while a beam cuts; bulge; hits
--   (each jump in the work pops a chunk); charge (chunks pop from that share
--   of the charge on) and tremble. Slams and pulses ring and pop by kernel.
--  rubble: per/min/max pieces by area (or halves/grid), up/out/spin ranges,
--   dark base, near (darker by the hit), dcap, scorch tone, count (per break),
--   seed (thrown from the seed cell top) and the extras.
--  contact: the own-break contact (nil = the projectile/pulse effect carries
--   it); sounds; light; hold class; streak lift/speed multipliers.
local C3=Color3.fromRGB
-- Pulse-kernel roles and who draws them: the Lancer (pulseShot), the
-- Crescent's slash and the Stormcaller's bolt (StrikeArt).
local PULSE_CODES={Z=true,G=true,V=true}
local ROLE_FX={
 -- The Striker (the starter miner) brings back the field rocks' break
 -- (owner, Nov 22: "the rock turns black, then splits in half with an
 -- angle"): it blackens as the beam works, then the chunk comes away as two
 -- charred halves hinged at its foot that fall open, then crumble.
 -- Owner follow-up: "not every rock should be black. and the splitting rock
 -- effect should only be for select drones". Then: "sometimes the laser
 -- drones STILL turn stuff completely black and cut it in half -> not good".
 -- No Striker chars or splits any more (the big-chunk Lc variant is gone).
 -- Then: "there should still be blackening of rock". The cut cell darkens
 -- toward charcoal as the beam works, never black, never split, and
 -- rubble near the hit comes away scorched. Then: "some blackening is still
 -- needed. its impossible to see what you are mining": a third of the way
 -- dark as soon as the beam bites, about two thirds by the break.
 -- Owner, Nov 23: the old dark scorched rubble back ("get the old
 -- blackening from a while ago back"): rubble by the hit darkens up to 85%.
 L={proxy={tone=C3(34,26,24),cap=.68,start=.5,src='progress',mesh={ripple={amp=.09,len=2.4,speed=4.5,glow=.55}}},
  rubble={per=3,min=1,max=4,up={4,7},out={3,6},spin={2,4},dark={.06,.2},near=.6,dcap=.85},
  contact='Striker',sounds='classic',light=true,hold='auto',lift=1,speed=1},
 C={proxy={tone=C3(90,72,58),cap=.4,slam=true,mesh={}},
  rubble={per=3.6,min=1,max=4,up={46,60},out={4,8},spin={1.2,2.6},dark={.06,.15},near=.3,dcap=.6,scorch=C3(118,108,91),friction=.3,pattern='ring',
   trail={{smoke=true,color=C3(176,166,152),tr={.78,1},size={.7,1.8},speed={.5,1},life={.6,1},rate=8,accel=1,most=8,stop=1}}},
  contact='Charger',quake=true,sounds={{cue='breaker_fracture',pitch=.78},{cue='crystal_split',rock=9},{cue='metal_land',pitch=.5,level=1.5}},light=true,hold='heavy',lift=2,speed=.8},
 B={proxy={tone=C3(25,12,45),cap=.55,src='progress',tremble=.03,mesh={charge=.25,tremble=.05}},carve=true,
  rubble={per=4,min=2,max=4,up={24,34},out={2,5},spin={10,18},dark={.3,.4},near=.6,dcap=.9,scorch=C3(38,18,58),pattern='column',
   -- Burnt by the energy: each piece trails a faint, wide purple smoke.
   trail={{smoke=true,color=C3(132,70,210),tr={.86,1},size={1.2,2.8},speed={.5,1.5},life={.9,1.4},rate=9,accel=1,most=10,stop=1.3}}},
  -- The ball bursts: purple sparks and a wide, very faint purple smoke where it hit.
  spray={{color={C3(246,226,255),C3(150,84,255)},tr={.1,1},size={.22,0},speed={9,20},life={.4,.9},drag=3,accel=-18,spread=80,count=26,light=.9},
   {smoke=true,color=C3(120,64,200),tr={.84,1},size={2.4,5.5},speed={1,3},life={1.4,2.2},drag=1,accel=1.2,spread=180,count=7}},
  sounds={{cue='crystal_split',pitch=.9}},hold='split',lift=1.4,speed=1},
 N={proxy={cap=.15,mesh={hits=true}},carve=true,
  rubble={per=.9,min=2,max=6,up={0,2},out={0,1},spin={1,3},dark={.05,.1},near=.15,dcap=.3,pattern='crumble'},
  sounds={{cue='crystal_split',pitch=1.25,level=.7}},hold='piece',lift=1,speed=1},
 U={proxy={cap=.1,ball=true,mesh={ripple={amp=.07,len=3,speed=2.5,glow=.4},bulge=.3}},
  rubble={per=2.2,min=1,max=5,up={4,6},out={1,3},spin={2,4},dark={.02,.06},near=.1,dcap=.2,scorch=C3(200,240,245),float=.7},
  contact='Bubbler',sounds={{cue='crystal_split',pitch=.8}},light=true,hold='split',lift=1,speed=.8},
 H={proxy={halves=true,mesh={ripple={amp=.08,len=2,speed=5.5,glow=.5}}},
  rubble={halves=true,per=5,min=1,max=3,up={8,11},out={6,10},spin={3,5},dark={.06,.2},near=.6,dcap=.85},
  contact='Halver',sounds={{cue='crystal_split'}},light=true,hold='heavy',lift=.9,speed=1.1},
 -- Crescent: every slash shears the rock along its cut; the last one
 -- throws the sheared pieces off along the slash with a few pastel stars.
 G={proxy={pulse=true,mesh={}},
  rubble={per=2.2,min=1,max=5,up={7,11},out={14,22},spin={3,6},dark={.04,.1},near=.3,dcap=.5,scorch=C3(150,120,200),pattern='jet'},
  spray={{color={C3(255,240,214),C3(226,150,230)},tr={0,1},size={.16,0},speed={5,12},life={.5,1},drag=2,accel=2,spread=120,count=14,light=1}},
  sounds={{cue='tool_slice',pitch=1.15},{cue='crystal_split',pitch=1.05}},hold='split',lift=1,speed=1.1},
 Y={proxy={tone=C3(20,8,40),cap=.55,compress=.1,mesh={ripple={amp=.1,len=2.2,speed=-4.5,glow=.6}}},
  rubble={per=2.2,min=1,max=6,up={14,20},out={1,3},spin={6,10},dark={.2,.3},near=.6,dcap=.9,scorch=C3(20,8,32),implode=.12},
  contact='Singularity',sounds={{cue='crystal_impact',pitch=.76}},light=true,hold='heavy',lift=1.3,speed=.6},
 -- Starfall: nothing touches the rock until the star lands (the projectile
 -- carries the contact); then a pressure strike throws it up and out, the
 -- pieces trailing faint blue sparkle.
 M={proxy={cap=0,mesh={}},carve=true,
  rubble={per=2.4,min=1,max=5,up={18,26},out={6,12},spin={4,8},dark={.1,.2},near=.5,dcap=.7,scorch=C3(86,100,160),pattern='ring',
   trail={{color={C3(220,236,255),C3(80,120,255)},tr={0,1},size={.12,0},speed={.5,1.5},life={.3,.6},rate=14,accel=-2,most=8,stop=.9,light=1}}},
  spray={{color={C3(236,244,255),C3(90,130,255)},tr={0,1},size={.2,0},speed={8,18},life={.4,.9},drag=2.5,accel=-6,spread=90,count=22,light=1}},
  sounds={{cue='crystal_split',pitch=.95}},hold='heavy',lift=1.3,speed=1.2},
 I={proxy={tone=C3(190,235,255),cap=0,pow=1,mesh={ripple={amp=.06,len=2.6,speed=2.2,glow=.5,beat=1.2}}},
  rubble={per=.6,min=3,max=10,count=34,up={8,12},out={12,20},spin={14,24},dark={.3,.4},near=0,dcap=.4,scorch=C3(190,235,255),glass=true,friction=.05,pattern='shatter'},
  contact='Frostbite',sounds={{cue='crystal_snap',pitch=1.31},{cue='crystal_split',pitch=1.15}},light=true,hold='split',lift=1,speed=1.2},
 -- Stormcaller: each strike scorches and jolts the rock where it bites;
 -- the break jumps apart, crackling, with violet sparks.
 V={proxy={pulse=true,mesh={}},
  rubble={per=2.2,min=1,max=5,up={13,17},out={2,5},spin={2,4},dark={.15,.3},near=.6,dcap=.85,jitter=.12,scorch=C3(86,62,130),pattern='waves'},
  spray={{color={C3(255,240,255),C3(170,70,255)},tr={0,1},size={.14,0},speed={12,24},life={.2,.5},drag=4,accel=-18,spread=100,count=20,light=1}},
  sounds={{cue='coil_hit',pitch=1.19,seq=.12},{cue='crystal_electric',pitch=1.1}},hold='split',lift=1,speed=1},
 P={proxy={tone=C3(44,28,32),cap=.5,src='late',mesh={charge=.45,tremble=.06}},carve=true,
  -- A giant laser (owner, Nov 22): the burnt rock is blown far out of the
  -- hit, smoking and shedding embers, and a spray of hot embers flies far.
  rubble={per=1.6,min=1,max=6,count=30,up={30,44},out={24,38},spin={6,12},dark={.7,.8},near=.2,dcap=.9,scorch=C3(12,6,10),seed=true,pattern='blast',
   trail={{color={C3(255,236,214),C3(255,70,100)},tr={0,1},size={.16,0},speed={1,3},life={.3,.6},rate=24,accel=-10,most=12,stop=1.1,light=1},
    {smoke=true,color=C3(40,30,34),tr={.7,1},size={.6,1.8},speed={.5,1},life={.6,1},rate=10,accel=2,most=12,stop=1.4}}},
  spray={{color={C3(255,250,240),C3(255,80,110),C3(90,20,30)},tr={0,1},size={.24,0},speed={45,85},life={.9,1.7},drag=.5,accel=-30,spread=75,count=70,light=1},
   {color={C3(255,220,230),C3(255,60,96)},tr={.1,1},size={.5,0},speed={18,34},life={.4,.8},drag=2,accel=-10,spread=180,count=24,light=1}},
  sounds={{cue='crystal_split',rock=9},{cue='ramiel_blast',level=.75}},hold='heavy',lift=1.8,speed=2.2},
 A={proxy={mesh={charge=.45,tremble=.05}},carve=true,
  -- Nomad lifts the broken rock into the air, holds it, and hurls it down
  -- (not the same blast as Ramiel).
  rubble={per=3,min=1,max=4,count=30,up={14,18},out={2,5},spin={4,8},dark={.1,.2},near=.5,dcap=.8,scorch=C3(30,26,24),seed=true,pattern='levitate'},
  sounds={{cue='crystal_split',rock=9}},hold='heavy',lift=1.5,speed=1.2},
 Z={proxy={pulse=true,mesh={}},
  rubble={per=2.2,min=1,max=5,up={6,9},out={18,26},spin={4,8},dark={.1,.2},near=.5,dcap=.85,scorch=C3(60,40,20),pattern='jet'},
  sounds={{cue='crystal_split',pitch=1.1}},hold='split',lift=1.1,speed=1.1},
 -- The player's shovel (owner, Nov 26: "unique break effects, dont just
 -- reuse the laser effects"). No beam, glow, scorch or light: each scoop
 -- cracks the cell a step and knocks a chip loose (mesh hits); the last one
 -- heaves it up and it crumbles into loose earth-coloured clods, with a
 -- spray of dirt, a low dust cloud, a spade's thunk and gravel.
 -- (Owner, Nov 29: "it is also unclear WHAT you are hitting"): the cell
 -- under the pick heaves up out of the ground blow by blow (lift), so it is
 -- the one thing moving there.
 -- (Owner, Dec 3: "rocks pop upwards for no reason": the heave, the pop at
 -- each crack and the chips thrown high are gone. The cell stays in the
 -- ground and is driven a little into it by each blow (still, punchAt);
 -- its chips and pebbles go low, away from you.)
 S={proxy={tone=C3(96,82,68),cap=.34,still=true,mesh={hits=true}},
  rubble={per=2.6,min=2,max=5,up={6,10},pebbleUp={4,8},out={2,5},spin={2,5},dark={.02,.06},near=.1,dcap=.2,friction=.7,pattern='crumble',quick=.06,
   trail={{smoke=true,color=C3(200,184,160),tr={.8,1},size={.5,1.3},speed={.3,.8},life={.5,.9},rate=6,accel=.5,most=6,stop=.7}}},
  spray={{color={C3(158,128,98),C3(112,94,80)},tr={0,1},size={.34,0},speed={8,16},life={.35,.7},drag=2,accel=-50,spread=55,count=22},
   {smoke=true,color=C3(214,200,182),tr={.55,1},size={1.2,3.4},speed={1,3},life={.8,1.3},drag=2,accel=.6,spread=140,count=8}},
  sounds={{cue='shovel_break',pitch=.95,level=1},{cue='stone_land',pitch=.78,level=1.1},{cue='gravel_clink',pitch=.9,level=.8}},hold='piece',lift=1,speed=.9},
}
-- A thrown item's bang (DigCube Blast; owner, Nov 29: "they should always
-- explode something, or at least launch parts somewhat with force and have
-- unique flashes for rock breaks and particle effects"): the crater's rock
-- is blown up and out, scorched, trailing green sparks and smoke, under a
-- hot white-green spray, a ring of dust and a green flash on the pit.
-- ItemView draws the bomb's own fireball, chunks and goo over it.
ROLE_FX.J={proxy={cap=0,mesh={}},
 rubble={per=1.8,min=1,max=5,count=30,up={30,44},out={20,32},spin={8,16},dark={.25,.4},near=.5,dcap=.75,scorch=C3(46,70,40),pattern='blast',
  trail={{color={C3(236,255,214),C3(120,220,90)},tr={0,1},size={.18,0},speed={1,3},life={.3,.6},rate=20,accel=-8,most=12,stop=1,light=1},
   {smoke=true,color=C3(70,80,62),tr={.72,1},size={.6,1.6},speed={.5,1},life={.6,1},rate=8,accel=2,most=10,stop=1.2}}},
 spray={{color={C3(255,255,240),C3(150,240,110),C3(60,120,40)},tr={0,1},size={.26,0},speed={30,60},life={.5,1.1},drag=1,accel=-30,spread=80,count=40,light=1},
  {color={C3(200,255,170),C3(110,210,80)},tr={.15,1},size={.55,0},speed={10,22},life={.5,.9},drag=2,accel=-40,spread=160,count=18},
  {smoke=true,color=C3(150,160,140),tr={.55,1},size={2,5},speed={2,5},life={1,1.6},drag=1.5,accel=1.5,spread=180,count=8}},
 sounds={{cue='breaker_fracture',pitch=.9,level=.9},{cue='crystal_split',rock=9}},quake=true,light=true,hold='heavy',lift=1.6,speed=1.6}
-- The newer items' breaks (Items, DigCube Quake/Tesla/Well/Trench/Shaft;
-- Nov 30). Quake Stake: the wave heaves each top cell straight up in a
-- ring of dust and it drops back as gravel. Tesla Coil: the struck rock
-- jumps apart crackling, cyan sparks off every piece. Gravity Well: the
-- ground falls in on itself (implode) under a violet haze. Ramiel: the
-- trench's rock is blown out burning, red embers. Orbital: the shaft's
-- rock goes straight up out of it, pink-hot, smoking.
ROLE_FX.K={proxy={cap=0,mesh={}},
 rubble={per=2.4,min=1,max=4,up={22,30},out={2,5},spin={2,5},dark={.05,.12},near=.3,dcap=.4,friction=.6,pattern='crumble',
  trail={{smoke=true,color=C3(214,190,160),tr={.75,1},size={.8,2},speed={.3,.8},life={.6,1},rate=8,accel=.6,most=8,stop=.9}}},
 spray={{color={C3(255,220,170),C3(170,120,80)},tr={0,1},size={.3,0},speed={8,16},life={.4,.8},drag=2,accel=-50,spread=50,count=14},
  {smoke=true,color=C3(220,200,176),tr={.5,1},size={1.6,4},speed={2,5},life={.9,1.5},drag=2,accel=.4,spread=170,count=6}},
 sounds={{cue='stone_land',pitch=.7,level=1},{cue='gravel_clink',pitch=.8,level=.7}},hold='piece',lift=1.4,speed=1}
ROLE_FX.T={proxy={pulse=true,mesh={}},
 rubble={per=2,min=1,max=5,up={14,20},out={6,12},spin={8,14},dark={.1,.2},near=.6,dcap=.6,jitter=.14,scorch=C3(40,70,90),pattern='waves',
  trail={{color={C3(240,252,255),C3(80,210,255)},tr={0,1},size={.12,0},speed={1,3},life={.15,.35},rate=26,accel=0,most=10,stop=.8,light=1}}},
 spray={{color={C3(255,255,255),C3(110,225,255)},tr={0,1},size={.16,0},speed={18,34},life={.15,.4},drag=4,accel=-10,spread=110,count=30,light=1}},
 sounds={{cue='coil_hit',pitch=1.3,seq=.1},{cue='crystal_electric',pitch=1.2}},light=true,hold='split',lift=1.1,speed=1.3}
ROLE_FX.W={proxy={tone=C3(30,10,50),cap=.5,compress=.12,mesh={ripple={amp=.1,len=2,speed=-5,glow=.6}}},
 rubble={per=2.2,min=1,max=6,up={10,16},out={1,3},spin={8,14},dark={.25,.35},near=.6,dcap=.8,scorch=C3(40,12,60),implode=.14,
  trail={{color={C3(250,220,255),C3(190,90,255)},tr={0,1},size={.12,0},speed={.5,1.5},life={.3,.6},rate=14,accel=-2,most=8,stop=.9,light=1}}},
 sounds={{cue='crystal_impact',pitch=.7}},light=true,hold='heavy',lift=1.2,speed=.7}
ROLE_FX.R={proxy={tone=C3(44,28,32),cap=.5,mesh={}},
 rubble={per=1.8,min=1,max=5,count=26,up={26,38},out={10,20},spin={6,12},dark={.5,.65},near=.3,dcap=.8,scorch=C3(40,12,18),pattern='blast',
  trail={{color={C3(255,236,214),C3(255,60,96)},tr={0,1},size={.16,0},speed={1,3},life={.3,.6},rate=22,accel=-10,most=12,stop=1.1,light=1},
   {smoke=true,color=C3(46,32,38),tr={.72,1},size={.6,1.6},speed={.5,1},life={.6,1},rate=8,accel=2,most=10,stop=1.3}}},
 spray={{color={C3(255,250,240),C3(255,70,100),C3(90,20,30)},tr={0,1},size={.22,0},speed={30,60},life={.6,1.2},drag=.6,accel=-30,spread=70,count=30,light=1}},
 sounds={{cue='crystal_split',rock=9}},light=true,hold='piece',lift=1.6,speed=1.8}
ROLE_FX.O={proxy={tone=C3(25,12,45),cap=.5,mesh={}},carve=true,
 rubble={per=2.6,min=2,max=5,up={40,58},out={3,7},spin={8,16},dark={.35,.5},near=.6,dcap=.85,scorch=C3(50,18,62),pattern='column',
  trail={{color={C3(255,240,250),C3(255,84,217)},tr={0,1},size={.18,0},speed={1,3},life={.3,.7},rate=22,accel=-6,most=12,stop=1.2,light=1},
   {smoke=true,color=C3(60,40,70),tr={.75,1},size={.8,2.2},speed={.5,1.2},life={.8,1.3},rate=8,accel=2,most=10,stop=1.5}}},
 spray={{color={C3(255,255,255),C3(255,90,220),C3(110,60,255)},tr={0,1},size={.24,0},speed={30,64},life={.6,1.2},drag=1,accel=-24,spread=40,count=36,light=1}},
 sounds={{cue='crystal_split',rock=9}},quake=true,light=true,hold='heavy',lift=2,speed=1.6}
-- A meteor's crater (DigCube Meteor, Meteors; Dec 6): its rock is blown up
-- and out, glowing hot at first and smoking, with orange embers; MeteorView
-- draws the fireball, the flash and the dust ring over it. A Nebula's or
-- Comet's crater (DigCube MeteorHold) breaks with no rubble of its own:
-- MeteorView lifts its rock into the air as chunks, and they become the
-- rubble when they come down (Field.meteorPile).
ROLE_FX.F={proxy={tone=C3(60,30,20),cap=.6,mesh={}},
 rubble={per=1.6,min=1,max=6,count=34,up={34,50},out={18,30},spin={6,14},dark={.45,.6},near=.4,dcap=.85,scorch=C3(52,24,14),pattern='blast',
  trail={{color={C3(255,240,214),C3(255,120,48)},tr={0,1},size={.2,0},speed={1,3},life={.3,.7},rate=24,accel=-8,most=14,stop=1.4,light=1},
   {smoke=true,color=C3(58,46,42),tr={.7,1},size={.7,2},speed={.5,1},life={.7,1.2},rate=10,accel=2,most=12,stop=1.6}}},
 spray={{color={C3(255,250,236),C3(255,140,60),C3(120,36,12)},tr={0,1},size={.26,0},speed={36,70},life={.7,1.4},drag=.7,accel=-30,spread=75,count=44,light=1},
  {smoke=true,color=C3(120,104,96),tr={.55,1},size={2.4,6},speed={2,6},life={1.2,2},drag=1.2,accel=1.6,spread=180,count=10}},
 sounds={{cue='crystal_split',rock=9}},quake=true,light=true,hold='heavy',lift=1.8,speed=1.8}
ROLE_FX.Q={proxy={cap=0,mesh={}},rubble={per=1,min=0,max=0,count=0,up={0,0},out={0,0},spin={0,0},dark={0,0},near=0,dcap=0},
 sounds={},hold='piece',lift=1,speed=1}
V.ROLE_FX=ROLE_FX
for code,fx in pairs(ROLE_FX) do fx.code=code end
local BIG_ATTACK={C=true,P=true,A=true,Y=true,J=true,O=true,W=true,F=true}
-- Chunk bulk (cube root of its volume, studs): tiny ~4, medium ~6,
-- large ~7.5, huge ~9. Big formations shake hard; large ones also pause.
local BIG_BULK=8
local PAUSE_BULK=6.8
-- Each type's own way of breaking the rock (filled in below, by V.BURST).
local SIG={} :: {[string]:any}
-- SpecialistContact plays its own cue; the break's sounds come from ROLE_FX.
local MUTE={play=function() end}
local function fxPart(parent: Instance,name: string,color: Color3,class: string?): BasePart
 local p=Instance.new((class or 'Part') :: any) :: BasePart
 p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.CastShadow=false;p.Material=Enum.Material.SmoothPlastic;p.Color=color;p.TopSurface=Enum.SurfaceType.Smooth
 p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent
 return p
end
-- Rock from glass, salt or wood ground (DigCube.GROUNDS, owner Dec 3)
-- breaks into pieces of it. A see-through share goes on as
-- LocalTransparencyModifier (this client only), so every fade and hide
-- below (Transparency 0..1) works unchanged. nil leaves the part as it is
-- (a role's own glass rubble), unless `reset` (the pooled chips): plain rock.
local function groundPiece(part: BasePart,kind: string?,reset: boolean?)
 local g=kind and DigCube.GROUNDS[kind]
 if g then
  part.Material=g.material;part.MaterialVariant=''
  part.LocalTransparencyModifier=g.t;part.Reflectance=g.sheen
 elseif reset then
  part.Material=ROCK;part.MaterialVariant=ROCK_VARIANT;part.LocalTransparencyModifier=0;part.Reflectance=0
 end
end

function V.new(ctx: any)
 if not ctx.holder then return V.newField(ctx) end
 return V.chunkView(ctx)
end
function V.chunkView(ctx: any)
 local self=setmetatable({ctx=ctx,beams={},splits={},frags={},banners={},dust={},puffs=0,mine={},cellColor={},cellCode={},cellAccent={},cutStage={},flashes={},pending={},floors={},cracks={},crackCells={},sinks={},cube=nil,origin=Vector3.zero,
  generation=-1,applied=0,random=Random.new(),connections={},tapAt=0,geodes={},geodeOwner={},localOpened={},sealedIds={},chains={},frost={},hints={},shots={},slashes={},bolts={}},V)
 local fx=Instance.new('Folder');fx.Name='DigCubeFX';fx.Parent=workspace
 self.fx=fx
 V.dbg('DbgViewsMade')
 self:watch()
 if not ctx.holder then
  table.insert(self.connections,ctx.world.ChildAdded:Connect(function(child) if child.Name=='DigCube' then self:watch() end end))
 end
 -- Needler hints (gem cells near its breaks) for this player: markers soon.
 if Players.LocalPlayer then
  table.insert(self.connections,Players.LocalPlayer:GetAttributeChangedSignal('DigHints'):Connect(function() self.sparkleAt=0 end))
 end
 if not ctx.field then
  table.insert(self.connections,UIS.InputBegan:Connect(function(input,processed) self:inputBegan(input,processed) end))
  table.insert(self.connections,UIS.InputEnded:Connect(function(input,processed) self:inputEnded(input,processed) end))
 end
 return self
end

function V:watch()
 local holder=self.ctx.holder or self.ctx.world:FindFirstChild('DigCube')
 if not holder or holder==self.holder then return end
 self.holder=holder
 local function watchDust(folder: Instance)
  for _,child in ipairs(folder:GetChildren()) do self:addDust(child,false) end
  table.insert(self.connections,folder.ChildAdded:Connect(function(child) self:addDust(child,true) end))
 end
 local folder=holder:FindFirstChild('Dust')
 if folder then watchDust(folder)
 else
  table.insert(self.connections,holder.ChildAdded:Connect(function(child) if child.Name=='Dust' then watchDust(child) end end))
 end
 table.insert(self.connections,holder.AttributeChanged:Connect(function(name)
  if name=='Generation' or name=='OpCount' or string.sub(name,1,3)=='Ops' then self:sync() end
  if name=='Geodes' then self:syncGeodes() end
  if name=='Brittle' then self:syncBrittle() end
 end))
 self:sync()
 self:syncBrittle()
end

function V:reduced(): boolean
 return self.ctx.reduced~=nil and self.ctx.reduced()==true
end

function V:colorAt(y: number,x: number?,z: number?): Color3
 return rgb(DigCube.colorAt(self.cube,x or self.cube.width*.5,y,z or self.cube.width*.5))
end

function V:buildPad()
 if self.pad then self.pad:Destroy() end
 local W=self.cube.width
 local at=self.origin+Vector3.new(-5,self.cube.height,W*.5) -- on the ground beside the pit
 local pad=Instance.new('Part');pad.Name='DigLaunchPad'
 pad.Shape=Enum.PartType.Cylinder;pad.Size=Vector3.new(.5,7,7)
 pad.CFrame=CFrame.new(at+Vector3.new(0,.25,0))*CFrame.Angles(0,0,math.rad(90))
 pad.Anchored=true;pad.CanCollide=false;pad.CanQuery=false;pad.CanTouch=false
 pad.Material=Enum.Material.SmoothPlastic;pad.Color=Color3.fromRGB(226,150,62);pad.Transparency=.2
 pad.Parent=self.fx
 local emitter=Instance.new('ParticleEmitter')
 emitter.Texture='rbxasset://textures/particles/sparkles_main.dds'
 emitter.Color=ColorSequence.new(Color3.fromRGB(255,206,120))
 emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.45),NumberSequenceKeypoint.new(1,0)})
 emitter.Lifetime=NumberRange.new(.8,1.3);emitter.Rate=8;emitter.Speed=NumberRange.new(9,14)
 emitter.EmissionDirection=Enum.NormalId.Right;emitter.SpreadAngle=Vector2.new(8,8);emitter.LightEmission=.2
 emitter.Parent=pad
 self.pad=pad;self.padAt=at
 -- The lighting switch stands just past the launch pad (FunFX.lightSwitch).
 if self.lightSwitch then self.lightSwitch:Destroy();self.lightSwitch=nil end
 if self.ctx.lightSwitch then
  self.lightSwitch=self.ctx.lightSwitch(self.fx,at+Vector3.new(0,0,-8),function() self:restorePitLight() end)
 end
end

-- Operation n of the replicated list (64 per attribute), or nil if not here yet.
function V:opAt(n: number): string?
 local chunk=self.holder:GetAttribute('Ops'..(math.floor((n-1)/64)+1))
 if type(chunk)~='string' then return nil end
 local i=0
 local want=(n-1)%64+1
 for entry in string.gmatch(chunk,'[^;]+') do i+=1;if i==want then return entry end end
 return nil
end

function V:sync()
 local holder=self.holder
 if not holder then return end
 local seed=holder:GetAttribute('Seed');local generation=holder:GetAttribute('Generation') or 0
 local origin=holder:GetAttribute('Origin')
 if type(seed)~='number' or typeof(origin)~='Vector3' then return end
 local count=holder:GetAttribute('OpCount') or 0
 if generation~=self.generation then
  -- A field chunk builds from the world seed and its grid coordinates,
  -- spread over frames (one chunk at a time); sync runs again when done.
  local chunk=holder:GetAttribute('Chunk')
  local fieldFolder=holder.Parent
  local worldSeed=fieldFolder and fieldFolder:GetAttribute('WorldSeed')
  if type(worldSeed)=='number' then DigCube.useBiomes(worldSeed) end
  local built=nil
  if type(chunk)=='string' and type(worldSeed)=='number' then
   if self.ready and self.ready.generation==generation then
    built=self.ready.cube;self.ready=nil
   else
    if self.building then return end
    self.building=generation
    local field=self.ctx.field
    task.spawn(function()
     while field and field.building do task.wait() end
     if self.dead then return end
     if field then field.building=true end
     local i,j=DigCube.parseChunkKey(chunk)
     local t0=os.clock()
     local ok,cube=pcall(DigCube.buildChunk,worldSeed,i :: number,j :: number,generation,function()
      if os.clock()-t0>.003 then task.wait();t0=os.clock() end
     end)
     if field then field.building=false end
     self.building=nil
     if self.dead then return end
     if ok and cube.seed~=seed then (warn or print)('[DigField] chunk '..chunk..' seed differs from the server: '..tostring(cube.seed)..' vs '..tostring(seed)) end
     if ok then self.ready={generation=generation,cube=cube};self:sync()
     else (warn or print)('[DigField] chunk '..chunk..' build failed: '..tostring(cube)) end
    end)
    return
   end
  end
  for _,f in ipairs(self.frags) do self:dropShard(f) end
  self.frags={};self.mine={};self.cellColor={};self.cellCode={};self.cellAccent={};self.cutStage={}
  self.sealedIds={};self.chains={}
  self:clearCracks()
  self:clearFrost()
  self.generation=generation;self.origin=origin
  self.cube=built or DigCube.build(seed)
  -- Cuts made before this client saw the cube play no effects.
  self.applied=0
  while self.applied<count do
   local entry=self:opAt(self.applied+1)
   if not entry then break end
   self.applied+=1
   local op=DigCube.parseOp(entry)
   if op then
    if op.staged then self:markStage(op) end
    self:markSealed(op)
    DigCube.applyOp(self.cube,op)
   end
  end
  if not self.ctx.field or self.ctx.pad then self:buildPad() end
  self:clearSparkles()
  self:clearGeodes()
  self:syncGeodes()
  self:syncBrittle()
  return
 end
 local now=os.clock()
 while self.applied<count do
  local s=self:opAt(self.applied+1)
  if not s then break end
  self.applied+=1
  -- One parser for the server, the clients and the tests (DigCube op grammar v2).
  local op=DigCube.parseOp(s)
  if op then
   op.kind='c';op.partial=op.staged
   -- The rock that breaks here, cut the way the role cuts (its pieces mode):
   -- a nested stage's shell, or what is left of the cells after the last
   -- stage (the same shapes the server carved). Sealed and opened cells,
   -- and sequence breaks, go whole.
   local pieces=DigCube.pieces(self.cube,op.cells,self:opMode(op))
   if op.staged then
    local piece=pieces[op.stage or 1]
    op.parts=piece and piece.shell or nil
    self:markStage(op)
   elseif op.geode or op.sealed then
    op.parts=nil
   else
    local final=pieces[#pieces]
    local parts=final and final.parts or {}
    if op.except then
     local kept={}
     for _,part in ipairs(parts) do if not op.except[part.cell] then table.insert(kept,part) end end
     parts=kept
    end
    op.parts=parts
   end
   self:markSealed(op)
   -- Out of the cube first, so shards land on the floor the break leaves.
   for _,id in ipairs(DigCube.applyOp(self.cube,op)) do self:cellGone(id) end
   if op.sealed then self:sealBeat(op,now)
   -- A sealed cell this client already opened on landing: its break played.
   elseif not (op.geode and self.localOpened[op.cells[1]]) then self:split(op,now) end
  end
 end
end
-- How an op's rock comes apart: sequence breaks, seals and opened geodes go
-- as whole cells; otherwise the role's pieces mode (terrace without a code).
function V:opMode(op: any): string
 if op.flag=='C' or op.sealed or op.geode then return 'none' end
 local style=op.code and DigCube.STYLES_BY_CODE[op.code]
 return style and style.pieces or 'terrace'
end
-- The role that broke it: the op's code, else the code last seen cutting
-- one of its cells, else a Striker.
function V:opStyle(op: any): any
 if op.code and DigCube.STYLES_BY_CODE[op.code] then return DigCube.STYLES_BY_CODE[op.code] end
 for _,id in ipairs(op.cells) do
  local code=self.cellCode[id]
  if code and DigCube.STYLES_BY_CODE[code] then return DigCube.STYLES_BY_CODE[code] end
 end
 return DigCube.STYLES.Striker
end
-- Cells that sealed into geodes (K) stay in the cube until they open, but
-- are never cut again: no proxy is built over them, even from a drone's
-- DigOp that still names them for a frame after the seal.
function V:markSealed(op: any)
 if op.sealed then
  for _,id in ipairs(op.cells) do self.sealedIds[id]=true end
 elseif op.geode then
  for _,id in ipairs(op.cells) do self.sealedIds[id]=nil end
 end
end
-- A terrace stage that broke stays broken: its proxy never comes back.
function V:markStage(op: any)
 local key=DigCube.key(op.cells)
 self.cutStage[key]=math.max(self.cutStage[key] or 0,op.stage or 1)
end
-- A cell left the cube: its hint marker and frost go with it.
function V:cellGone(id: number)
 local hint=self.hints[id]
 if hint then hint:Destroy();self.hints[id]=nil end
 local slab=self.frost[id]
 if slab and not slab.fadeAt then slab.fadeAt=os.clock() end
end

-- Sparse, soft particles: a lit dust puff in the rock's color and a few
-- small bright discs. The dust takes the scene's light instead of glowing.
function V:puff(at: Vector3,color: Color3,scale: number,glints: number)
 if self:reduced() or self.puffs>=10 then return end
 local anchor=fxPart(self.fx,'DigPuff',color);anchor.Transparency=1;anchor.Size=Vector3.one*.05;anchor.Position=at
 self.puffs+=1
 anchor.Destroying:Connect(function() self.puffs-=1 end)
 local dust=Instance.new('ParticleEmitter');dust.Name='Dust'
 EnergyDisc.configure(dust,1.1*scale,.42,.5,1.6,.25)
 dust.LightEmission=0;dust.LightInfluence=1;dust.Brightness=1
 dust.Color=ColorSequence.new(color:Lerp(Color3.fromRGB(255,246,226),.5))
 dust.Enabled=false;dust.Rate=0
 dust.EmissionDirection=Enum.NormalId.Top;dust.SpreadAngle=Vector2.new(80,80)
 dust.Speed=NumberRange.new(4*scale,10*scale);dust.Lifetime=NumberRange.new(.3,.55);dust.Drag=5
 dust.Acceleration=Vector3.new(0,1,0)
 dust.Parent=anchor;dust:Emit(math.floor(6+4*scale))
 if glints>0 then
  local spark=Instance.new('ParticleEmitter');spark.Name='Glints'
  EnergyDisc.configure(spark,.3*scale,.05,1,0,.3)
  spark.LightEmission=.6;spark.LightInfluence=0;spark.Brightness=1
  spark.Color=ColorSequence.new(color:Lerp(Color3.fromRGB(255,246,224),.65))
  spark.Enabled=false;spark.Rate=0
  spark.EmissionDirection=Enum.NormalId.Top;spark.SpreadAngle=Vector2.new(70,70)
  spark.Speed=NumberRange.new(9,18);spark.Lifetime=NumberRange.new(.25,.5);spark.Drag=2
  spark.Acceleration=Vector3.new(0,-34,0)
  spark.Parent=anchor;spark:Emit(glints)
 end
 task.delay(1.3,function() anchor:Destroy() end)
end

-- The Charger's weight (owner, Nov 22: "dropped with a lot of weight and a
-- metallic sound causing an animated part shockwave"). A slam rings the
-- rock around the hit: slabs of rock burst up out of the surface as the
-- front passes, tip outward and sink back, on the chunks' stop-motion grid
-- (RockChunks.FPS); a ring of dust rolls out along the ground. The final
-- break sends a wider, taller one with a dust column. Your own slams also
-- clang (metal) and hit the camera; other players' are smaller and quieter.
local BLACK_SPRAY=Color3.new(0,0,0)
local WAVE_MAX,WAVE_UP=4,.4 -- live waves; seconds each slab is out
local DUST_TEXTURE='rbxasset://textures/particles/smoke_main.dds'
local CIRCLE_TEXTURE='rbxasset://textures/ui/VR/circleWhite.png'
-- A particle look from a plain spec (ROLE_FX spray and rubble trails):
-- {smoke, color (one or a gradient list), tr, size, speed, life (pairs),
-- drag, accel (up), spread, rate, light}. Marked so the global randomizer
-- and the role particle look leave it as designed: these keep their speed
-- (a laser's embers really do fly far).
local function specEmitter(parent: Instance,spec: any): ParticleEmitter
 local e=Instance.new('ParticleEmitter');e.Name=spec.smoke and 'Smoke' or 'Embers'
 e:SetAttribute('Randomized',true);e:SetAttribute('RoleParticle',true)
 e.Enabled=false;e.Rate=spec.rate or 0
 e.Texture=spec.smoke and DUST_TEXTURE or CIRCLE_TEXTURE
 local c=spec.color
 if typeof(c)=='Color3' then e.Color=ColorSequence.new(c)
 else
  local keys={}
  for i,col in ipairs(c) do table.insert(keys,ColorSequenceKeypoint.new((i-1)/math.max(1,#c-1),col)) end
  e.Color=ColorSequence.new(keys)
 end
 e.Transparency=NumberSequence.new(spec.tr[1],spec.tr[2])
 e.Size=NumberSequence.new(spec.size[1],spec.size[2])
 e.Speed=NumberRange.new(spec.speed[1],spec.speed[2]);e.Lifetime=NumberRange.new(spec.life[1],spec.life[2])
 e.Drag=spec.drag or 0;e.Acceleration=Vector3.new(0,spec.accel or 0,0)
 e.SpreadAngle=Vector2.new(spec.spread or 180,spec.spread or 180);e.EmissionDirection=Enum.NormalId.Top
 e.LightEmission=spec.light or 0;e.LightInfluence=spec.light and 0 or 1
 e.Rotation=NumberRange.new(0,360);e.RotSpeed=NumberRange.new(-60,60)
 e.Parent=parent
 return e
end
-- A break's spray (ROLE_FX.spray): what the attack throws out of the rock.
function V:spray(at: Vector3,specs: {any},owned: boolean)
 if self:reduced() then return end
 local anchor=fxPart(self.fx,'DigSpray',BLACK_SPRAY);anchor.Transparency=1;anchor.Size=Vector3.one*.4;anchor.Position=at+Vector3.yAxis*.3
 for _,spec in ipairs(specs) do
  specEmitter(anchor,spec):Emit(math.floor(spec.count*(owned and 1 or .45)))
 end
 task.delay(3,function() anchor:Destroy() end)
end
function V:shockwave(at: Vector3,owned: boolean,big: boolean)
 -- (SHARD_DARK is declared further down, so it is nil here: its colour inline.)
 if self:reduced() then return end
 self.waves=self.waves or {}
 if #self.waves>=WAVE_MAX then return end
 local o=self.origin
 local r=self.random
 local rock=self.holder and self.holder:FindFirstChild('Rock')
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances=rock and {rock} or {}
 local reach=big and 8.5 or 5.5
 local rings=big and 3 or 2
 local wave={born=os.clock(),speed=big and 15 or 12,slabs={}}
 for k=1,rings do
  local f=(k-1)/math.max(1,rings-1)
  local radius=1.4+(reach-1.4)*f
  local n=math.floor((owned and 1 or .6)*(6+radius*2))
  local turn=r:NextNumber(0,math.pi*2)
  for i=1,n do
   local a=turn+(i-1)*math.pi*2/n+r:NextNumber(-.15,.15)
   local dir=Vector3.new(math.cos(a),0,math.sin(a))
   local flat=at+dir*(radius+r:NextNumber(-.35,.35))
   -- On the rock around the hit (none where it is already dug away).
   local hit=rock and workspace:Raycast(flat+Vector3.yAxis*2.5,Vector3.new(0,-6,0),params)
   if hit and hit.Normal.Y>.6 then
    local l=hit.Position-o
    local size=Vector3.new(r:NextNumber(.6,1.05),r:NextNumber(.5,.85),r:NextNumber(.45,.8))*(big and 1.3 or 1)*(1.15-.4*f)
    local part=fxPart(self.fx,'SlamSlab',self:colorAt(l.Y-.02,l.X,l.Z):Lerp(Color3.fromRGB(46,38,36),r:NextNumber(.12,.3)))
    part.Material=ROCK;part.MaterialVariant=ROCK_VARIANT;part.CastShadow=true;part.Size=size;part.Transparency=1
    table.insert(wave.slabs,{part=part,dir=dir,base=hit.Position,dist=(hit.Position-at).Magnitude,size=size,
     height=r:NextNumber(.75,1.1)*(1-.45*f)*(big and 1.6 or 1),tilt=math.rad(r:NextNumber(24,42)),yaw=r:NextNumber(-.5,.5)})
   end
  end
 end
 table.insert(self.waves,wave)
 -- Dust rolling out along the ground (a big break also throws a column).
 local anchor=fxPart(self.fx,'SlamDust',Color3.fromRGB(46,38,36));anchor.Transparency=1
 anchor.Size=Vector3.new(.2,2.4,2.4);anchor.CFrame=CFrame.new(at+Vector3.yAxis*.3)*CFrame.Angles(0,0,math.pi/2)
 local tone=self:colorAt(at.Y-o.Y-.02,at.X-o.X,at.Z-o.Z):Lerp(Color3.fromRGB(236,226,206),.45)
 local function dust(name: string,shape: Enum.ParticleEmitterShape,speed: {number},life: {number},size: number,n: number)
  local e=Instance.new('ParticleEmitter');e.Name=name;e.Enabled=false;e.Rate=0
  e.Texture=DUST_TEXTURE;e.Shape=shape;e.ShapeInOut=Enum.ParticleEmitterShapeInOut.Outward;e.ShapeStyle=Enum.ParticleEmitterShapeStyle.Surface
  e.Color=ColorSequence.new(tone);e.LightEmission=0;e.LightInfluence=1
  e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,size*.45),NumberSequenceKeypoint.new(1,size)})
  e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(.6,.65),NumberSequenceKeypoint.new(1,1)})
  e.Speed=NumberRange.new(speed[1],speed[2]);e.Lifetime=NumberRange.new(life[1],life[2]);e.Drag=5
  e.Acceleration=Vector3.new(0,1.5,0);e.RotSpeed=NumberRange.new(-40,40);e.Rotation=NumberRange.new(0,360)
  e.Parent=anchor;e:Emit(n)
 end
 dust('RingDust',Enum.ParticleEmitterShape.Cylinder,{14,22},{.6,1.1},big and 3 or 2.2,(owned and 1 or .5)*(big and 30 or 18))
 if big then dust('ColumnDust',Enum.ParticleEmitterShape.Sphere,{8,16},{1,1.6},3.4,owned and 16 or 8) end
 task.delay(2,function() anchor:Destroy() end)
end
function V:stepWaves()
 local waves=self.waves
 if not waves or #waves==0 then return end
 local fps=RockChunks.FPS
 for i=#waves,1,-1 do
  local w=waves[i]
  -- Stop-motion, like the chunks (owner, Nov 22: "animate them at like 8fps").
  local t=math.floor((os.clock()-w.born)*fps)/fps
  local live=false
  for _,slab in ipairs(w.slabs) do
   local u=(t-slab.dist/w.speed)/WAVE_UP
   if u<1 then live=true end
   if u<=0 or u>=1 then
    slab.part.Transparency=1
   else
    local h=math.sin(math.pi*u^.7)
    slab.part.Transparency=0
    slab.part.CFrame=CFrame.lookAt(slab.base,slab.base+slab.dir)*CFrame.new(0,slab.height*h-slab.size.Y*.5,0)
     *CFrame.Angles(-slab.tilt*h,slab.yaw,0)
   end
  end
  if not live then
   for _,slab in ipairs(w.slabs) do slab.part:Destroy() end
   table.remove(waves,i)
  end
 end
end
-- One slam lands (the impact, before any break it causes).
function V:slamHit(at: Vector3,owned: boolean,wave: boolean)
 local ctx=self.ctx
 local level=owned and 1 or .5
 if ctx.audio then
  ctx.audio:play('metal_land',at,{pitch=.52+self.random:NextNumber(-.03,.03),level=1.6*level})
  ctx.audio:play('breaker_contact',at,{level=level})
  ctx.audio:play('crystal_impact',at,{pitch=.58,level=.8*level})
 end
 if wave then self:shockwave(at,owned,false) end
 -- The smasher's slam is a big attack: felt across the dig, harder when it is yours.
 if ctx.beat then ctx.beat('Slam',at,workspace:GetServerTimeNow(),owned and 1 or .35) end
end

-- Rubble: the broken rock itself. Each cell of a broken piece is cracked
-- into two or three chunky pieces (cut through its middle at random angles),
-- each a prism of the cell's own outline, so for a moment the hole holds
-- exactly the rock that was there. When the server has registered the
-- rubble collision groups the pieces are real loose parts: they pop free,
-- fall, tumble and pile up on an invisible floor at the bottom of the hole
-- (they touch nothing else, so players and the rock still being carved
-- cannot fling them), then shrink and fade. Without the groups they slump
-- and tip by hand. One pebble per rock drop stays to collect and flies to
-- its owner when the server credits it.
local SHARD_CUT,SHARD_MAX=60,110 -- live pieces: cells stop being cut up, then stop making rubble
-- Owner, Nov 23 (night): "make it so that rock debris is picked up when you
-- touch it instead of fading overtime". true: rubble that belongs to rock
-- dust (rock the server will pay for) no longer shrinks or sinks away. It
-- lands, comes to rest (anchored, so a resting pile costs no physics),
-- drops again when the rock under it is dug, and stays until its owner
-- touches a piece; then the whole pile flies into their bag. Other rubble
-- still fades. false: one pebble per pile stays (the Nov 23 behaviour).
V.TOUCH_RUBBLE=true
-- Vacuum drones' hose mouths, by helper key (HelperView writes them; the
-- pieces of a pile a drone is on fly to its mouth). V.onHose(key,color,at)
-- is called as each piece goes in.
V.HOSES={} :: {[string]:{mouth:Vector3}}
V.onHose=nil :: ((string,Color3,Vector3) -> ())?
-- (HelperView draws each vacuum drone's cone, specks and swirl with the
-- player vacuum's own: DigVacuum.newCone, drawConeAt.)
V.VACUUM=DigVacuum
-- Owner, Nov 24: only the vacuum takes rubble, and a paid pile's pieces are
-- not flown to the backpack when the vacuum is off; they wait for it.
V.VACUUM_ONLY=true
local RESTING_MAX=480 -- resting pieces kept per chunk view; past it the oldest piles far from you thin to one piece
-- (72, was 45: a plot is 48 studs across, so from one edge of your own pit
-- its far side was past 45 and its rubble was thinned while you watched;
-- Studio's tally counted 31 to 70 collectible pieces fading in a 60 s dig.
-- 72 covers a whole plot from any of its corners.)
local THIN_NEAR=72 -- studs: piles this close to you are never thinned (owner, Nov 24: "large chunks of gravel randomly disappear")
local REST_SPEED=1.2 -- studs/s: a loose piece this slow comes to rest
local REST_BY=3.5 -- seconds after release a loose piece rests at the latest
local REST_CHECK=1 -- seconds between checks that the rock under a resting piece is still there
-- Live rubble (owner, Nov 24: "keep things simple, physical, and tactile").
-- A resting piece is anchored and passes through everything, so the pile was
-- a ghost: you walked through boulders, a piece whose neighbours had been
-- vacuumed away stayed leaning on nothing, and one whose rock was dug out
-- slid straight down without turning. Now a resting piece can WAKE: it goes
-- back to real physics for a moment (on the rock, against the other moving
-- pieces), then rests again where it ends up. Three things wake it:
--  * the pile slumps: the vacuum pops a piece loose and the pieces round and
--    over it lose their footing, tip toward the gap and tumble (V:slump)
--  * the rock under it is dug away: it falls into the hole and rolls,
--    instead of being lowered (V:restOnRock)
--  * you: walking through the pile shoulders pieces aside, light ones
--    skitter and heavy ones only rock; landing in it from a jump throws
--    them out round your feet (V:stepWade)
-- Client-only and yours alone, as all rubble drawing is; what is collected
-- is still the server's pile. V.LIVE_RUBBLE=false puts the ghost pile back.
V.LIVE_RUBBLE=true
local WAKE_MAX=30 -- pieces awake at once (a break's own pieces are not counted)
local WAKE_AGAIN=.9 -- seconds before the same piece can be disturbed again
local WAKE_REST={.3,2.4} -- a woken piece rests once slow after the first, by the second at the latest
local WAKE_SPIN=3 -- rad/s: and once it has nearly stopped turning
local WAKE_HOLD=.4 -- seconds the vacuum leaves a slumping piece to fall before it takes it
local SLUMP_REACH=3.6 -- studs (flat) round a taken piece that feel it go
local SLUMP_MOST=5 -- pieces one taken piece can disturb
local FALL_STEP=.7 -- studs the rock under a piece must drop for it to fall (less: it is eased down)
local KICK_REACH=2.4 -- studs (flat) from your feet a piece is shouldered aside
local KICK_SPEED=5 -- studs/s you must be moving
local KICK_GAP=.07 -- seconds between pieces you knock
local STOMP_SPEED=22 -- studs/s you must be falling to land with a thump
local STOMP_REACH=5 -- studs (flat) the landing throws pieces out
-- Rubble never hides you (owner, Nov 22, of the rock: "make sure rocks never
-- block the camera when you are digging, they just become sorta
-- transparent"). The rock got that from Invisicam, but rubble is drawn here
-- and Invisicam does not see it: walking into a pit full of it, you and the
-- whole view vanished under the slabs (seen in recorded Play, Nov 24). A
-- collectible piece between the camera and you (or over you) goes
-- see-through and comes back when it no longer hides you; the pieces past
-- you, where the vacuum points, stay solid. V.SEE_RUBBLE=false turns it off.
V.SEE_RUBBLE=false -- (owner, Nov 25: "remove the visibility thing where rocks become see through")
-- Down in a pit it is back (owner, Dec 9, of the release playtest's "in a
-- pit full of rubble only your hat shows": "Yes, in pits"): while you stand
-- PIT_SEE or more of the pit's depth share down (stepLamp: 0 on the ground,
-- 1 about twelve studs down), rubble between the camera and you goes
-- see-through. On the ground it stays solid.
V.SEE_IN_PIT=true
V.PIT_SEE=.15
local SEE_CLEAR=.9 -- how see-through such a piece is (several overlap)
local SEE_LINE=4 -- studs from the line from the camera to you
local SEE_EASE=.14 -- seconds to fade out or back
-- Rubble ages (owner, Nov 28: "there is lag if you just run around breaking
-- pieces. make it so all rock parts slowly shrink over time with a curve
-- that gets faster"). A collectible piece shrinks with its pile's age
-- (DigCube.rubbleScale over DigCube.RUBBLE_LIFE, from the dust part's Born
-- on the server's clock, so the server and every client agree), its foot
-- kept on the rock, and goes once it is under AGE_GONE of its size; the
-- server drops the pile then. It is resized only in AGE_STEP steps, and a
-- piece that has not moved is not redrawn, so a resting pile costs little.
-- (Fields, not locals: this bundle is at Luau's 200-local limit.)
V.AGE_STEP=.01
V.AGE_GONE=.05
-- (Dec 8) Seconds a stray piece (no pile claimed it, so no rock to collect)
-- lies before it shrinks away, each its own pick; and how long the pieces
-- of a pile you walked away from are kept to come back as they were (after
-- that the pile comes back as fresh pieces, dustPebble).
V.STRAY={25,70}
V.KEEP_AWAY=900
-- A piece that stays until it is collected (or its dust crumbles).
local function stays(f: any): boolean
 return f.dust~=nil and not f.dust.goneAt and (V.TOUCH_RUBBLE or f.keeper==true)
end
-- Owner, Nov 23, on a frame of the Nov 22 12:45 build (578ded8): "that old
-- picture ... had much better debris. get that debrris treatment vibe back.
-- where the rocks did not go flying, they were the same color". That
-- treatment, for every drone type: a broken cell comes apart into Voronoi
-- pieces in the rock's own colour (darkened 6-30% at random so the pieces
-- read apart, never scorched), each pops a little (2-6 studs/s out, 5-11
-- up, a random tumble), lands in the hole and rests there; after
-- RUBBLE_REST the lowest piece shrinks away, then the next, so the pile
-- sinks into the hole. No aimed throws, no hinged halves or chain hops, no
-- high-flying chips, no smoke trails. V.CLASSIC_RUBBLE=false restores the
-- per-type throws of Nov 22-23.
V.CLASSIC_RUBBLE=true
-- Owner, Nov 23 (night): "also have some force applied to broken rocks, just
-- not nearly as much" (as the flying throws): out 6-12 and up 14-24 studs/s
-- (was 2-6 and 5-11), about a stud or two up and two to four along, away
-- from the hit; friction .6 (was .8) so a piece slides a little.
local CLASSIC_FX={classic=true,per=11,min=1,max=6,up={14,24},out={6,12},spin={4,7},dark={.06,.3},near=0,dcap=.3,friction=.6}
-- The pickaxe's cell comes apart the same way, with a smaller pop (owner,
-- Dec 3: "rocks pop upwards for no reason").
V.SHOVEL_FX=table.clone(CLASSIC_FX);V.SHOVEL_FX.up={5,9};V.SHOVEL_FX.out={3,7}
-- Owner, Dec 6: "player mining STILL has an issue where rocks teleport up.
-- i think you instantiate the rocks in the same spot before moving them".
-- Right: a drone's cells are carved out of the rock as soon as it is on
-- station, but the pickaxe's cell is carved by the server a moment after its
-- break, so its pieces were let loose inside rock still standing, and the
-- physics shoved them out on top of it (the jump up). A pickaxe piece now
-- holds still, hidden in its cell, until the rock under it is gone (checked
-- by a ray, rockStands), and only then pops loose; PICK_WAIT at the most.
V.PICK_WAIT=1.5 -- (a field: this bundle is at Luau's 200-local limit)
-- TEST (owner, Nov 23: "the game is FAR too cluttered", "it is REALLY hard
-- to see depth"; Nov 24: "simple, physical, and tactile"). A cell's pieces
-- are the whole cell: about 3.5 studs across and a full layer tall, bigger
-- than you, and they lie until vacuumed, so a dug pit was buried in slabs to
-- its rim (recorded Play, Nov 24: no terrace or layer colour to be seen, and
-- boulders going into a hand vacuum). Each piece now crumbles as it tumbles:
-- it leaves the rock full size and is down to RUBBLE_REST_SCALE of that by
-- the time it lands (CRUMBLE seconds after it cracks free). The same number
-- of pieces, worth the same. 1 keeps them full size.
-- Owner, Nov 24 (night): "make the rubble have a range where it could be 60
-- or could be full": each piece picks its own size in this range.
V.RUBBLE_REST_SCALE={.6,1}
-- Owner, Nov 25: "get mostly big rubble pieces back. i liked how they
-- looked. also, you can make it so that the biggest pieces split instead".
-- Most pieces now stay full size: only RUBBLE_SMALL of them pick a size from
-- the range above. And a piece over RUBBLE_SPLIT square studs across is cut
-- in two where it breaks (while the break's piece budget allows).
V.RUBBLE_SMALL=.2
V.RUBBLE_SPLIT=15
-- Owner, Nov 24 (night): "make sure it cant float". A resting piece is held
-- up only by rock (resting pieces pass through each other), so one that came
-- to rest on other rubble, or was stopped in the air, hung there. When a
-- piece rests its lowest point is measured against the rock under it; more
-- than FLOAT_GAP above it and it falls again (FLOAT_TRIES times at most: a
-- piece balanced on a ledge with its middle over the hole is then let be).
local FLOAT_GAP=.6
local FLOAT_TRIES=3
local CRUMBLE={.12,.6}
local SHARD_DARK=Color3.fromRGB(46,38,36)
local SHARD_GAP=.9 -- pieces start slightly apart, so the cracks between them show
local SHARD_FADE=.45
local SHARD_LIFE=1.25 -- seconds of tumbling before a loose piece fades
-- Lower friction and a little more bounce: pieces tumble a bit longer.
local RUBBLE=PhysicalProperties.new(2.6,.5,.2,1,1)
-- Owner, Nov 23: the old strongly scorched rubble is back (each role's dcap,
-- up to .9); the .5 cap from "some rocks are just straight black" is lifted.
local DARK_MAX=.9 -- the most any rubble darkens toward its scorch tone
local RUBBLE_SHRINK=2.4 -- seconds a loose piece takes to shrink away, still tumbling (Dec 6: was .42, "too fast"; Dec 8: was 1.1)
local RUBBLE_SLOW=3 -- studs/s: a piece this slow starts shrinking before it stops
local RUBBLE_SETTLE=.3 -- seconds after release before slowness counts
local RUBBLE_REST=20 -- seconds the pile rests before the bottom pieces start to go (Dec 8: was 1.15)
local RUBBLE_STEP=.6 -- one piece every this many seconds, lowest first (Dec 8: was .07)
local RUBBLE_VANISH=2.4 -- each shrinks away this fast (Dec 6: was .18, "too fast"; Dec 8: was .8)
-- A quick ripple through every break (owner, Nov 22): the pieces by the hit
-- let go first and the rest follow in a fast wave outward, about 70 studs a
-- second, with a slight rise just before each one goes. Roles that already
-- time their pieces by distance (ring, waves, rows) keep their own wave.
local RIPPLE_DELAY=.014 -- seconds per stud from the hit
local RIPPLE_LIFT=.14 -- studs a piece rises as the wave reaches it
local RIPPLE_OWN={ring=true,waves=true,rows=true,char=true}
-- The char split (field rocks' break): the halves fall open around a hinge
-- at the chunk's foot over CHAR_OPEN s (ease-out cubic), lean a little more,
-- and crumble into rubble at CHAR_DELAY. Angles per side as the field rocks.
local CHAR_OPEN,CHAR_DELAY=.24,.42
local CHAR_ANGLE={.46,.63}
local CHAR=Color3.new(0,0,0)
local CHAR_MAX=.45 -- the most a char half darkens toward black
-- Every cell splits (owner, Nov 23: "each cell have a nice split animation"
-- and, for multi-cell cuts, "a chain reaction where each cell opens one by
-- one from the beam cell"). Each cell cracks along a line pointing back at
-- the beam, its two halves fall open on hinges at their outer feet (the
-- char split's motion, without the char), then each half breaks into the
-- role's rubble and is thrown. Cells open in hops outward from the beam's
-- cell. The Striker keeps its darker, wider char split; the Halver (its own
-- halves), Gridcutter (grid), Singularity (implosion) and Bubbler (glass)
-- keep their own breaks.
local SPLIT_ANGLE={.2,.3} -- radians each half falls open
-- No hold: a cell's halves fly apart the moment it cracks (owner, Nov 23:
-- "there is still some lag between the rock breaking and the rocks flying
-- out"), spinning open about their hinges (SPLIT_SPIN) and pushed apart
-- (SPLIT_PUSH). Any pause is the client freeze, which stops everything.
local SPLIT_HOLD=0 -- seconds a cell stays open before its halves fly
local SPLIT_SPIN={7,12} -- rad/s each half turns open about its hinge as it flies
local SPLIT_PUSH={3,6} -- studs/s the halves are pushed apart
local CHAIN_STEP=.05 -- seconds per hop outward from the beam's cell
-- Thrown further, by real velocity (owner: "actually goes further, makes use
-- of physics and forces"): the role's throw times DEBRIS_THROW, stronger
-- near the beam (DEBRIS_NEAR at the beam, 1 at DEBRIS_FALLOFF studs and out).
local DEBRIS_THROW,DEBRIS_UP=1.6,1.2
local DEBRIS_NEAR,DEBRIS_FALLOFF=1.35,10
-- Aimed throws (owner, Nov 23: "the rubble is a regression. it should be
-- thrown better"): a piece picks where it lands, on the rock past the hole
-- (DEBRIS_REACH studs past where it starts, times the role's spread), finds
-- that spot's real surface by a ray, and leaves at the one velocity that
-- arcs it there over an apex DEBRIS_APEX studs above (times the role's
-- height). Rising it passes through the rock (DigRubbleFresh); once it falls
-- it collides again and lands, bounces and tumbles. Plain, ring, waves,
-- rows, jet, shatter and blast breaks aim; crumble, column, levitate and
-- fountain keep their own motion.
local DEBRIS_REACH={2.5,6}
local DEBRIS_APEX={1.4,9}
local AIMED={plain=true,ring=true,waves=true,rows=true,jet=true,shatter=true,blast=true}
-- Light chips (owner, Nov 22): now and then a much smaller piece breaks off
-- the top of a chunk and, weighing less, flies far higher than the rest.
local PEBBLE_CHANCE=.25 -- per piece
local PEBBLE_MAX=6 -- per break
local PEBBLE_SCALE={.2,.34} -- of the piece's outline
local PEBBLE_UP={2.4,3.2} -- times the role's top pop speed
local PEBBLE_UP_MIN,PEBBLE_UP_MAX=12,64
-- The part of a convex polygon on the side (v-c).n <= 0.
local function cutPoly(poly: {{number}},cx: number,cz: number,nx: number,nz: number): {{number}}
 local out={}
 local n=#poly
 for k=1,n do
  local a,b=poly[k],poly[k%n+1]
  local da=(a[1]-cx)*nx+(a[2]-cz)*nz;local db=(b[1]-cx)*nx+(b[2]-cz)*nz
  if da<=0 then table.insert(out,a) end
  if (da<0 and db>0) or (da>0 and db<0) then
   local t=da/(da-db)
   table.insert(out,{a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t})
  end
 end
 return out
end
-- Gridcutter rubble: a convex polygon cut by axis-aligned lines every `step`
-- studs (cube-local grid), widened until it makes at most `most` pieces.
local function gridSplit(poly: {{number}},step: number,most: number): {{{number}}}
 local minX,maxX,minZ,maxZ=math.huge,-math.huge,math.huge,-math.huge
 for _,v in ipairs(poly) do minX=math.min(minX,v[1]);maxX=math.max(maxX,v[1]);minZ=math.min(minZ,v[2]);maxZ=math.max(maxZ,v[2]) end
 local s=step
 while (math.floor(maxX/s)-math.floor(minX/s)+1)*(math.floor(maxZ/s)-math.floor(minZ/s)+1)>most do s*=1.25 end
 local out={}
 for gx=math.floor(minX/s),math.floor(maxX/s) do
  local column=cutPoly(cutPoly(poly,gx*s,0,-1,0),(gx+1)*s,0,1,0)
  if #column>=3 then
   for gz=math.floor(minZ/s),math.floor(maxZ/s) do
    local cell=cutPoly(cutPoly(column,0,gz*s,0,-1),0,(gz+1)*s,0,1)
    if #cell>=3 and DigCube.polyArea(cell)>.03 then table.insert(out,cell) end
   end
  end
 end
 return #out>0 and out or {poly}
end
local function middle(poly: {{number}}): (number,number,number)
 local area,cx,cz=0,0,0
 local n=#poly
 for k=1,n do
  local a,b=poly[k],poly[k%n+1]
  local cross=a[1]*b[2]-b[1]*a[2]
  area+=cross;cx+=(a[1]+b[1])*cross;cz+=(a[2]+b[2])*cross
 end
 if math.abs(area)<1e-6 then
  local x,z=0,0
  for _,v in ipairs(poly) do x+=v[1];z+=v[2] end
  return 0,x/n,z/n
 end
 return math.abs(area)*.5,cx/(3*area),cz/(3*area)
end
-- Two or three chunky convex pieces of a cell outline.
function V:crackCell(poly: {{number}},pieces: number,fixed: number?,twist: number?): {{{number}}}
 local _,cx,cz=middle(poly)
 local angle=fixed or self.random:NextNumber(0,math.pi)
 local nx,nz=math.cos(angle),math.sin(angle)
 local a,b=cutPoly(poly,cx,cz,nx,nz),cutPoly(poly,cx,cz,-nx,-nz)
 local out={}
 for _,piece in ipairs({a,b}) do if #piece>=3 then table.insert(out,piece) end end
 if pieces>=3 and #out==2 then
  local big=middle(out[1])>middle(out[2]) and 1 or 2
  local _,px,pz=middle(out[big])
  local turn=angle+math.pi*.5+(twist or self.random:NextNumber(-.4,.4))
  local mx,mz=math.cos(turn),math.sin(turn)
  local c,d=cutPoly(out[big],px,pz,mx,mz),cutPoly(out[big],px,pz,-mx,-mz)
  if #c>=3 and #d>=3 then table.remove(out,big);table.insert(out,c);table.insert(out,d) end
 end
 return #out>0 and out or {poly}
end
-- The topmost dig rock under a point (nil without a hit).
function V:surfaceY(at: Vector3): number?
 local holder=self.holder
 if not holder then return nil end
 local ok,y=pcall(function()
  local params=self.rayParams
  if not params then
   params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include
   self.rayParams=params
  end
  params.FilterDescendantsInstances={holder}
  local hit=workspace:Raycast(Vector3.new(at.X,self.origin.Y+self.cube.height+40,at.Z),Vector3.new(0,-(self.cube.height+80),0),params)
  return hit and hit.Position.Y
 end)
 return ok and y or nil
end
-- Is there still rock over `at` (a broken cell's foot)? One ray a frame per
-- spot at most.
function V:rockStands(at: Vector3): boolean
 local now=os.clock()
 local seen=self.rockSeen
 if not seen or seen.at~=now then seen={at=now};self.rockSeen=seen end
 local key=string.format('%.1f|%.1f',at.X,at.Z)
 if seen[key]==nil then
  local y=self:surfaceY(at)
  seen[key]=y~=nil and y>at.Y+.25
 end
 return seen[key]
end
-- Aim a released piece (AIMED): land on the rock past the hole, high arc.
function V:aimShard(f: any,primary: BasePart,fx: any)
 local r=self.random
 local g=(workspace.Gravity and workspace.Gravity>0) and workspace.Gravity or 196.2
 local dir=f.out
 if f.pattern=='jet' then dir=f.jet
 elseif f.pattern=='shatter' then dir=(f.out+Vector3.new(r:NextNumber(-.6,.6),0,r:NextNumber(-.6,.6))).Unit end
 local pos=primary.Position
 local near=f.near or 1
 local spread=math.clamp((fx.out[1]+fx.out[2])*.5/5,.6,3.5)
 local reach=math.max(1.5,r:NextNumber(DEBRIS_REACH[1],DEBRIS_REACH[2])*spread*near)
 local spot=Vector3.new(pos.X,0,pos.Z)+dir*reach
 local landY=self:surfaceY(spot) or (self.origin.Y+self.cube.height)
 local height=math.clamp((fx.up[1]+fx.up[2])*.5/9,DEBRIS_APEX[1],DEBRIS_APEX[2])*r:NextNumber(.8,1.25)*near
 local apex=math.max(pos.Y,landY)+height
 local vy=math.sqrt(2*g*math.max(apex-pos.Y,.05))
 local T=vy/g+math.sqrt(2*math.max(apex-landY,.05)/g)
 primary.AssemblyLinearVelocity=Vector3.new(spot.X-pos.X,0,spot.Z-pos.Z)/T+Vector3.yAxis*vy
 f.aimed={landY=landY,apex=apex}
 if self.freshReady then
  f.fresh=true
  for _,q in ipairs(f.parts) do q.part.CollisionGroup='DigRubbleFresh' end
 end
end
function V:physicsReady(): boolean
 local now=os.clock()
 if self.physics==nil or (not self.physics and now>=(self.physicsCheckAt or 0)) then
  self.physicsCheckAt=now+5
  local ok,ready=pcall(function()
   local physics=game:GetService('PhysicsService')
   return physics:IsCollisionGroupRegistered('DigRubble') and physics:IsCollisionGroupRegistered('DigRubbleFloor')
  end)
  self.physics=ok and ready==true
  local okF,fresh=pcall(function() return game:GetService('PhysicsService'):IsCollisionGroupRegistered('DigRubbleFresh') end)
  self.freshReady=okF and fresh==true
 end
 return self.physics==true
end
-- `rf` is the breaking role's ROLE_FX rubble: how many pieces, how high and
-- far they fly, how they spin, how scorched they are and any extras (Halver
-- halves, Gridcutter grid, Singularity implosion, Starforge molten, Bubbler
-- float, Resonator jitter). `center` is where the hit came from.
function V:shards(op: any,now: number,center: Vector3,rf: any?)
 local o=self.origin;local cube=self.cube
 local fx=rf or ROLE_FX.L.rubble
 if V.CLASSIC_RUBBLE then fx=op.code=='S' and V.SHOVEL_FX or CLASSIC_FX end
 -- (The pickaxe's hole is carved by the server after its break: its pieces
 -- wait for it, PICK_WAIT.)
 local waitRock=op.code=='S'
 -- Resting touch rubble checks the rock under it for a while after a break
 -- (the server carves the hole a moment later).
 self.brokeAt=math.max(self.brokeAt or 0,os.clock()+2.5)
 local loose=self:physicsReady()
 local made={}
 local pebbles={}
 local lo,hi=Vector3.new(math.huge,0,math.huge),Vector3.new(-math.huge,0,-math.huge)
 local floorY=math.huge
 local random=function() return self.random:NextNumber() end
 local function U(r: {number}): number return self.random:NextNumber(r[1],r[2]) end
 -- Biggest parts first: the per-break cap keeps the big pieces.
 local order=table.clone(self:opParts(op))
 table.sort(order,function(a,b) return DigCube.polyArea(a.poly)>DigCube.polyArea(b.poly) end)
 local cap=fx.count or 18
 local plane=(fx.halves or fx.char) and DigCube.split(cube,op.cells) or nil
 local baseY=math.huge
 for _,c in ipairs(order) do baseY=math.min(baseY,c.y0) end
 -- Each char half tips over its own outer foot (a shared center hinge
 -- would sink the outer edges into the pit floor).
 local reach={[-1]=.5,[1]=.5}
 if plane and fx.char then
  for _,c in ipairs(order) do for _,v in ipairs(c.poly) do
   local d=(v[1]-plane.cx)*plane.nx+(v[2]-plane.cz)*plane.nz
   reach[1]=math.max(reach[1],d);reach[-1]=math.max(reach[-1],-d)
  end end
 end
 -- Split every cell (SPLIT_*), in hops out from the beam's cell (CHAIN_STEP).
 local splitAll=not plane and not fx.grid and not fx.implode and not fx.glass and not fx.classic
 local hops: {[number]:number}={}
 if splitAll then
  local inOp,seedId,best={},nil,math.huge
  for _,c in ipairs(order) do
   if c.cell then
    inOp[c.cell]=true
    local cell=cube.cells[c.cell]
    local d=cell and (o.X+cell.cx-center.X)^2+(o.Z+cell.cz-center.Z)^2 or math.huge
    if d<best then seedId,best=c.cell,d end
   end
  end
  if seedId then
   hops[seedId]=0
   local queue,head={seedId},1
   while head<=#queue do
    local id=queue[head];head+=1
    for _,nb in ipairs(cube.cells[id].neighbors) do
     if inOp[nb] and hops[nb]==nil then hops[nb]=hops[id]+1;table.insert(queue,nb) end
    end
   end
   -- The cap keeps the chain's start: the beam's cell first, then by hop.
   table.sort(order,function(a,b)
    local ha,hb=a.cell and hops[a.cell] or 1e3,b.cell and hops[b.cell] or 1e3
    if ha~=hb then return ha<hb end
    return DigCube.polyArea(a.poly)>DigCube.polyArea(b.poly)
   end)
  end
 end
 local hot=0
 -- One direction for a jet (Lancer), one sweep axis for rows (Gridcutter).
 local ja=self.random:NextNumber(0,math.pi*2)
 local jetAxis=Vector3.new(math.cos(ja),0,math.sin(ja))
 for i,c in ipairs(order) do
  if #self.frags-(self.resting or 0)>=SHARD_MAX or #made>=cap then break end
  -- This cell's own split: a line through its middle pointing at the beam.
  local cellSplit
  if splitAll then
   local _,cx,cz=middle(c.poly)
   local radial=Vector3.new(o.X+cx-center.X,0,o.Z+cz-center.Z)
   local hop=c.cell and hops[c.cell]
   if hop==nil then hop=math.floor(radial.Magnitude/6) end
   local a=self.random:NextNumber(0,math.pi*2)
   local dir=radial.Magnitude>.6 and radial.Unit or Vector3.new(math.cos(a),0,math.sin(a))
   local n=Vector3.new(-dir.Z,0,dir.X)
   local reachS={[-1]=.5,[1]=.5}
   for _,v in ipairs(c.poly) do
    local d=(v[1]-cx)*n.X+(v[2]-cz)*n.Z
    reachS[1]=math.max(reachS[1],d);reachS[-1]=math.max(reachS[-1],-d)
   end
   cellSplit={cx=cx,cz=cz,n=n,dir=dir,radial=radial.Magnitude,start=self:reduced() and 0 or hop*CHAIN_STEP,reach=reachS,
    angle={self.random:NextNumber(SPLIT_ANGLE[1],SPLIT_ANGLE[2]),self.random:NextNumber(SPLIT_ANGLE[1],SPLIT_ANGLE[2])}}
  end
  for _,v in ipairs(c.poly) do
   lo=Vector3.new(math.min(lo.X,v[1]),0,math.min(lo.Z,v[2]));hi=Vector3.new(math.max(hi.X,v[1]),0,math.max(hi.Z,v[2]))
  end
  floorY=math.min(floorY,c.y0)
  -- Each part breaks into pieces of its own, the way the role cuts.
  local cut=#self.frags-(self.resting or 0)<SHARD_CUT
  local budget=math.max(1,cap-#made-(#order-i))
  local pieces={}
  if plane then
   -- Halver: each part in two along the chunk's split plane, then a few pieces.
   for side=-1,1,2 do
    local half=cutPoly(c.poly,plane.cx,plane.cz,-side*plane.nx,-side*plane.nz)
    if #half>=3 and DigCube.polyArea(half)>.03 then
     local n=cut and math.clamp(math.floor(DigCube.polyArea(half)/fx.per+.5),fx.min,fx.max) or 1
     for _,q in ipairs(DigCube.voronoiSplit(half,n,random)) do table.insert(pieces,{poly=q,side=side}) end
    end
   end
  elseif cellSplit then
   -- Two halves along the cell's own split line, then the role's pieces.
   local share=math.max(1,math.floor(math.min(budget,fx.max*2)/2))
   for side=-1,1,2 do
    local half=cutPoly(c.poly,cellSplit.cx,cellSplit.cz,-side*cellSplit.n.X,-side*cellSplit.n.Z)
    if #half>=3 and DigCube.polyArea(half)>.03 then
     local n=cut and math.clamp(math.floor(DigCube.polyArea(half)/fx.per+.5),1,math.max(fx.min,share)) or 1
     for _,q in ipairs(DigCube.voronoiSplit(half,n,random)) do table.insert(pieces,{poly=q,side=side}) end
    end
   end
  elseif fx.grid then
   for _,q in ipairs(cut and gridSplit(c.poly,fx.grid,12) or {c.poly}) do table.insert(pieces,{poly=q}) end
  else
   local n=cut and math.clamp(math.floor(DigCube.polyArea(c.poly)/fx.per+.5),fx.min,fx.max) or 1
   for _,q in ipairs(DigCube.voronoiSplit(c.poly,math.min(n,math.max(budget,fx.min)),random)) do table.insert(pieces,{poly=q}) end
   -- The biggest pieces split in two (RUBBLE_SPLIT).
   if fx.classic and cut then
    local out={}
    local room=budget-#pieces
    for _,piece in ipairs(pieces) do
     local halves=room>0 and DigCube.polyArea(piece.poly)>V.RUBBLE_SPLIT and DigCube.voronoiSplit(piece.poly,2,random) or nil
     if halves and #halves==2 then
      room-=1
      for _,q in ipairs(halves) do table.insert(out,{poly=q}) end
     else table.insert(out,piece) end
    end
    pieces=out
   end
  end
  for _,piece in ipairs(pieces) do
   if #made>=cap or #self.frags-(self.resting or 0)>=SHARD_MAX then break end
   local poly=piece.poly
   local _,mx,mz=middle(poly)
   local mid=o+Vector3.new(mx,(c.y0+c.y1)*.5,mz)
   -- The rock's own color, a little darker here and there so the pieces
   -- read as separate (and fresh-broken faces look deeper).
   -- Darker the closer it was to the hit (owner, Nov 22): scorched where
   -- the beam hit, fading to the plain rock tone a few studs out (Halver:
   -- along its cut).
   local near
   if plane then near=.6*math.exp(-math.abs((mx-plane.cx)*plane.nx+(mz-plane.cz)*plane.nz)/1.6)
   else near=fx.near*math.exp(-Vector3.new(mid.X-center.X,0,mid.Z-center.Z).Magnitude/2.6) end
   -- Never near-black (owner, Nov 22: "some rocks are just straight black"):
   -- darkened at most DARK_MAX toward the scorch, so the rock tone shows.
   local color=self:colorAt(c.y1-.01,mx,mz):Lerp(fx.scorch or SHARD_DARK,math.min(DARK_MAX,fx.dcap,U(fx.dark)+near))
   -- Charred: the split halves are dark, as the field rocks were, but never
   -- straight black (CHAR_MAX), so the rock still reads.
   if fx.char then color=color:Lerp(CHAR,math.min(CHAR_MAX,fx.charDark or .86)) end
   -- (The char halves are drawn whole while they open; they crack on release.)
   local k=(fx.char or cellSplit) and .985 or SHARD_GAP*(fx.implode and .75 or 1)
   local inverse=CFrame.new(mid):Inverse()
   local parts={}
   for _,w in ipairs(DigCube.polyWedges(poly,c.y0,c.y1)) do
    local part=fxPart(self.fx,'DigShard',color,'WedgePart');part.CastShadow=true;part.Material=ROCK;part.MaterialVariant=ROCK_VARIANT
    if fx.glass then part.Material=Enum.Material.Glass end
    groundPiece(part,DigCube.groundKind(mid.X,mid.Z))
    local size=Vector3.new(w.size[1],w.size[2],w.size[3])
    local frame=CFrame.fromMatrix(o+Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
     Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
    local rel=inverse*frame
    part.Size=size*k;part.CFrame=CFrame.new(mid)*(rel.Rotation+rel.Position*k)
    table.insert(parts,{part=part,size=size,rel=rel})
   end
   if #parts>0 then
    local height=c.y1-c.y0
    local out
    if plane then out=Vector3.new(plane.nx,0,plane.nz)*piece.side
    elseif cellSplit then
     -- Away from the beam, and off to its own half's side.
     local v=cellSplit.dir+cellSplit.n*(piece.side*.6)
     out=v.Unit
    else
     out=Vector3.new(mid.X-center.X,0,mid.Z-center.Z)
     local a=self.random:NextNumber(0,math.pi*2)
     out=out.Magnitude>.3 and out.Unit or Vector3.new(math.cos(a),0,math.sin(a))
    end
    -- Tips away from the hit (the hand-animated fallback too).
    local axis=Vector3.yAxis:Cross(out)+Vector3.new(self.random:NextNumber(-.3,.3),self.random:NextNumber(-.2,.2),self.random:NextNumber(-.3,.3))
    local rest=height*.5*SHARD_GAP*self.random:NextNumber(.45,.85)
    local landY=math.min(mid.Y,o.Y+c.y0+rest)
    local drop=mid.Y-landY
    -- All at once, the moment the pause ends (owner, Nov 22); an implosion
    -- or a jitter plays first, held in place.
    local delay=(fx.implode or fx.jitter or 0)
    -- Each role comes apart its own way (owner: not reskins): when each
    -- piece lets go.
    local flat=Vector3.new(mid.X-center.X,0,mid.Z-center.Z)
    local dist=flat.Magnitude
    local pattern=fx.pattern or (fx.char and 'char' or nil)
    if cellSplit then
     -- The chain: this cell opens at its hop, holds open, then lets go.
     delay+=cellSplit.start+(fx.char and CHAR_DELAY or SPLIT_HOLD)+self.random:NextNumber(0,.015)
     if pattern=='char' then pattern=nil end
    end
    if cellSplit and pattern~='crumble' and pattern~='levitate' and pattern~='fountain' then
     -- (A role's own wave timing is replaced by the chain.)
    elseif pattern=='char' then delay+=CHAR_DELAY+self.random:NextNumber(0,.05)
    elseif pattern=='ring' then delay+=dist*.035          -- a shockwave from the slam
    elseif pattern=='waves' then delay+=math.floor(dist/1.5)*.12 -- ringing out in steps
    elseif pattern=='rows' then delay+=math.max(0,(flat:Dot(jetAxis)+8))*.045 -- a sweep across
    -- (quick: the pickaxe's cell is open and gone in about four frames;
    -- owner, Dec 3: "shorten the animation for the rocks moving outwards. it
    -- should be like 4 frames max".)
    elseif pattern=='crumble' then delay+=self.random:NextNumber(0,fx.quick or .35)
    elseif pattern=='fountain' then delay+=self.random:NextNumber(0,.4)
    elseif pattern=='levitate' then delay+=self.random:NextNumber(0,.12) end
    local ripple=not RIPPLE_OWN[pattern or ''] and not cellSplit and not fx.quick
    if ripple then delay+=dist*RIPPLE_DELAY end
    local f={ripple=ripple and dist*RIPPLE_DELAY>.01,parts=parts,pattern=pattern,jet=jetAxis,k=k,scale=k,axis=axis.Magnitude>.05 and axis.Unit or Vector3.xAxis,
     turn=self.random:NextNumber(.6,1.8),
     from=mid,land=Vector3.new(mid.X,landY,mid.Z)+out*self.random:NextNumber(.1,.9),
     at=now+delay,pre=delay>0,center=center,fx=fx,
     T=.24+math.sqrt(2*drop/GRAVITY)*1.15,hop=self.random:NextNumber(.35,.95),
     wait=0,born=now,pos=mid,out=out,floor=o.Y+c.y0,rockAt=waitRock and Vector3.new(mid.X,o.Y+c.y0,mid.Z) or nil}
    if fx.char and plane and piece.side then
     local swing=CHAR_ANGLE[piece.side<0 and 1 or 2]
     local foot=o+Vector3.new(plane.cx,baseY,plane.cz)+out*reach[piece.side]
     f.char={hinge=foot,axis=Vector3.yAxis:Cross(out).Unit,out=out,angle=swing,gap=math.clamp(reach[piece.side]*.08,.1,.5)}
    elseif cellSplit and piece.side then
     -- Each half of this cell tips open on a hinge at its own outer foot.
     local side=piece.side
     local hingeOut=cellSplit.n*side
     local r=cellSplit.reach[side]
     local swing=fx.char and CHAR_ANGLE[side<0 and 1 or 2] or cellSplit.angle[side<0 and 1 or 2]
     f.char={hinge=o+Vector3.new(cellSplit.cx,c.y0,cellSplit.cz)+hingeOut*r,axis=Vector3.yAxis:Cross(hingeOut).Unit,out=hingeOut,
      angle=swing,gap=math.clamp(r*.08,.1,.5),start=cellSplit.start}
     f.near=1+(DEBRIS_NEAR-1)*math.clamp(1-cellSplit.radial/DEBRIS_FALLOFF,0,1)
    end
    -- Starforge: the rock by the hit comes out molten and cools.
    if fx.molten and near>.3 and hot<20 then
     hot+=1;f.hot={from=fx.molten,to=color,at=now}
     for _,q in ipairs(parts) do q.part.Color=fx.molten end
    end
    if loose then
     -- Loose pieces stay physical until their turn to go (bottom first).
     -- Welded at the release (releaseShard), so a held pre-pose is exact.
     f.loose=true;f.life=8
     local physical=fx.friction and PhysicalProperties.new(2.6,fx.friction,.12,1,1) or RUBBLE
     for _,q in ipairs(parts) do
      q.part.CollisionGroup='DigRubble';q.part.CustomPhysicalProperties=physical;q.part.CanCollide=true
     end
    end
    table.insert(self.frags,f);table.insert(made,f)
    if not fx.classic and #pebbles<PEBBLE_MAX and #self.frags-(self.resting or 0)<SHARD_MAX and not self:reduced() and self.random:NextNumber()<PEBBLE_CHANCE then
     local p=self:pebble(poly,c,mx,mz,color,f,fx,loose)
     if p then table.insert(self.frags,p);table.insert(pebbles,p) end
    end
   end
  end
 end
 -- After the chunks, so a chunk stays the pebble left to collect.
 for _,p in ipairs(pebbles) do table.insert(made,p) end
 -- The invisible floor the loose pieces land and pile on.
 if loose and #made>0 then
  local size=Vector3.new(hi.X-lo.X+14,2,hi.Z-lo.Z+14)
  local floor=fxPart(self.fx,'DigRubbleFloor',SHARD_DARK);floor.Transparency=1;floor.CanCollide=true
  floor.CollisionGroup='DigRubbleFloor';floor.Size=size
  floor.CFrame=CFrame.new(o.X+(lo.X+hi.X)*.5,o.Y+floorY-1,o.Z+(lo.Z+hi.Z)*.5)
  table.insert(self.floors,{part=floor,untilAt=now+1.15+.07*#made+4})
 end
 -- Bottom up, one by one: once the pile has landed, the lowest piece goes
 -- first, then the next lowest, so the rest sink and fall into the hole.
 if loose and #made>0 then
  table.insert(self.sinks,{frags=made,nextAt=now+RUBBLE_REST})
 end
 -- Rock dust the server already dropped here claims these pieces.
 for _,entry in pairs(self.dust) do
  if now-entry.born<4 and Vector3.new(entry.at.X-center.X,0,entry.at.Z-center.Z).Magnitude<14 then
   for _,f in ipairs(made) do self:claim(entry,f) end
   break
  end
 end
end

-- A light chip off the top of a chunk (PEBBLE_*): a small copy of the
-- chunk's outline sitting on it, hidden until the chunk lets go, then
-- thrown far higher than the chunks, spinning fast.
function V:pebble(poly: {{number}},c: any,mx: number,mz: number,color: Color3,f: any,fx: any,loose: boolean): any?
 local o=self.origin
 local s=self.random:NextNumber(PEBBLE_SCALE[1],PEBBLE_SCALE[2])
 local small={}
 for _,v in ipairs(poly) do table.insert(small,{mx+(v[1]-mx)*s,mz+(v[2]-mz)*s}) end
 if DigCube.polyArea(small)<.01 then return nil end
 local h=math.clamp((c.y1-c.y0)*s,.2,.6)
 local y0=c.y1+.02
 local mid=o+Vector3.new(mx,y0+h*.5,mz)
 local inverse=CFrame.new(mid):Inverse()
 local parts={}
 for _,w in ipairs(DigCube.polyWedges(small,y0,y0+h)) do
  local part=fxPart(self.fx,'DigShard',color,'WedgePart');part.CastShadow=true;part.Material=ROCK;part.MaterialVariant=ROCK_VARIANT
  if fx.glass then part.Material=Enum.Material.Glass end
  groundPiece(part,DigCube.groundKind(mid.X,mid.Z))
  part.Transparency=1
  local size=Vector3.new(w.size[1],w.size[2],w.size[3])
  local frame=CFrame.fromMatrix(o+Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
   Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
  local rel=inverse*frame
  part.Size=size;part.CFrame=CFrame.new(mid)*rel
  table.insert(parts,{part=part,size=size,rel=rel})
 end
 if #parts==0 then return nil end
 local p={near=f.near,parts=parts,pebble=true,hidden=true,clear=1,pattern=f.pattern,jet=f.jet,k=1,scale=1,axis=f.axis,
  turn=f.turn*2.5,from=mid,land=Vector3.new(mid.X,f.land.Y,mid.Z)+f.out*self.random:NextNumber(.8,1.8),
  at=f.at,pre=false,center=f.center,fx=fx,T=f.T*1.6,hop=self.random:NextNumber(2,3),wait=f.wait,born=f.born,
  pos=mid,out=f.out,floor=f.floor}
 if loose then
  -- No collisions until it goes (releaseShard), so nothing bumps a hidden chip.
  p.loose=true;p.life=8
  local physical=fx.friction and PhysicalProperties.new(2.6,fx.friction,.12,1,1) or RUBBLE
  for _,q in ipairs(parts) do q.part.CollisionGroup='DigRubble';q.part.CustomPhysicalProperties=physical end
 end
 return p
end
-- The slight rise a piece makes as the break's ripple reaches it.
local function rippleLift(f: any,now: number): Vector3
 if not f.ripple then return Vector3.zero end
 return Vector3.yAxis*RIPPLE_LIFT*math.clamp(1-(f.at-now)/.05,0,1)
end

-- A piece joins the rock dust it came from. The first one is the keeper: it
-- stays as a small pebble until the rock is collected (then flies to its
-- owner) or the dust expires.
function V:claim(entry: any,f: any)
 f.dust=entry;f.claimedEver=true;table.insert(entry.frags,f)
 if not entry.keeper then entry.keeper=f;f.keeper=true end
 if f.settled then self:solid(f) end
 -- Meteor rubble (Server scene.meteorAt; Meteors.TINT) wears its meteor's colour.
 local mc=entry.meteor
 if mc and not f.meteorTint then
  f.meteorTint=true
  for _,q in ipairs(f.parts) do q.part.Color=q.part.Color:Lerp(mc,V.METEOR_TINT) end
  if f.hot then f.hot.to=f.hot.to:Lerp(mc,V.METEOR_TINT) end
 end
end
V.METEOR_TINT=.42
-- A resting piece drops when the rock under it is dug away (checked every
-- REST_CHECK, only after a break in this view), falling to the new surface.
function V:restOnRock(f: any,now: number)
 local dt=math.clamp(now-(f.restStep or now),0,.1);f.restStep=now
 if now>=(f.restCheck or 0) and (f.restSeen or -1)<(self.brokeAt or 0) then
  f.restCheck=now+REST_CHECK+self.random:NextNumber(0,.3);f.restSeen=now
  local y=self:surfaceY(f.base.Position)
  if y and V.PILE_UP and stays(f) then
   local top=self:pileUnder(f)
   if top and top>y then y=top end
  end
  if y then
   if not f.restOff then
    -- It may not float (FLOAT_*): its lowest point belongs on the rock.
    local bottom=self:pieceBottom(f)
    if bottom-y>FLOAT_GAP and (f.floatTries or 0)<FLOAT_TRIES then
     f.floatTries=(f.floatTries or 0)+1
     f.restOff=math.max(.1,f.base.Position.Y-bottom)
    else f.restOff=math.max(.1,f.base.Position.Y-y) end
   end
   f.restTo=y+f.restOff
  end
 end
 if f.restTo and f.restTo<f.base.Position.Y-.02 then
  -- Live rubble: the rock under it has gone, so it falls into the hole and
  -- rolls (with whatever speed the vacuum let go of it at). A small step,
  -- or no room left to simulate it, and it is eased down as before.
  -- (Whatever lay on it looks again: Dec 8, pileUnder.)
  self.brokeAt=math.max(self.brokeAt or 0,now+1.5)
  if f.base.Position.Y-f.restTo>=FALL_STEP then
   -- (Just disturbed: it waits its moment and then falls for real.)
   if V.LIVE_RUBBLE and f.wokeEver and now<(f.wakeAt or 0) and (self.awake or 0)<WAKE_MAX then return end
   local r=self.random
   local v=f.wakeV or Vector3.new(r:NextNumber(-1.2,1.2),-1.5,r:NextNumber(-1.2,1.2))
   f.wakeV=nil
   if self:wake(f,now,v,r:NextUnitVector()*r:NextNumber(.6,2.2),'woke-fall') then return end
  end
  f.fallV=(f.fallV or 0)+GRAVITY*dt
  local down=math.min(f.fallV*dt,f.base.Position.Y-f.restTo)
  f.base-=Vector3.yAxis*down
 else f.fallV=0 end
end
-- Rock dust with no piece drawn (its rubble was never made here, or this
-- view was rebuilt when you came back to it): it is drawn again as a pile
-- of full-size pieces, the same irregular rock prisms the break makes, more
-- of them the more rock it holds. (Owner, Nov 25: "debris shrinks into tiny
-- weird piles if you leave and come back": it used to come back as one
-- 1.4-stud block per pile.)
function V:dustPebble(entry: any,now: number)
 entry.fallback=true
 V.dbg('DbgFallback')
 local color=entry.part:GetAttribute('Color')
 if typeof(color)~='Color3' then color=SHARD_DARK end
 local ground=self:surfaceY(entry.at) or entry.part:GetAttribute('FloorY') or entry.at.Y
 local r=self.random
 local o=self.origin or Vector3.zero
 -- Big flat slabs like the break's own pieces (wide, not tall).
 local pieces=math.clamp(math.ceil((entry.units or 1)/2)+1,3,5)
 for k=1,pieces do
  local spread=k==1 and 0 or 2.6
  local cx=entry.at.X+r:NextNumber(-spread,spread)-o.X
  local cz=entry.at.Z+r:NextNumber(-spread,spread)-o.Z
  local radius=r:NextNumber(1.5,2.5)
  local sides=r:NextInteger(5,7)
  local poly={}
  for i=1,sides do
   local a=(i+r:NextNumber(-.3,.3))/sides*math.pi*2
   local d=radius*r:NextNumber(.72,1.12)
   table.insert(poly,{cx+math.cos(a)*d,cz+math.sin(a)*d})
  end
  local h=r:NextNumber(.7,1.3)
  local y0=ground-o.Y+(k>2 and r:NextNumber(.2,.7) or 0)
  local mid=o+Vector3.new(cx,y0+h*.5,cz)
  local base=CFrame.new(mid)*CFrame.Angles(r:NextNumber(-.22,.22),r:NextNumber(0,math.pi*2),r:NextNumber(-.22,.22))
  local parts={}
  for _,w in ipairs(DigCube.polyWedges(poly,y0,y0+h)) do
   local part=fxPart(self.fx,'DigShard',color,'WedgePart');part.CastShadow=true;part.Material=ROCK;part.MaterialVariant=ROCK_VARIANT
   groundPiece(part,DigCube.groundKind(mid.X,mid.Z))
   local size=Vector3.new(w.size[1],w.size[2],w.size[3])
   local frame=CFrame.fromMatrix(o+Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
    Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
   local rel=CFrame.new(mid):Inverse()*frame
   part.Size=size;part.CFrame=base*rel
   table.insert(parts,{part=part,size=size,rel=rel})
  end
  if #parts>0 then
   local pos=base.Position
   local f={parts=parts,settled=true,base=base,settledAt=now,k=1,scale=1,at=now,T=0,wait=0,born=now,
    pos=pos,clear=0,axis=Vector3.xAxis,turn=0,from=pos,land=pos,hop=0,out=Vector3.xAxis,floor=ground}
   self:claim(entry,f);table.insert(self.frags,f)
  end
 end
end
-- Pieces built elsewhere (MeteorView's fallen chunks) join a pile of this
-- view as its rubble: each {parts={{part,size,rel}},base=CFrame}, lying
-- still where it came down, collected by the vacuum like any piece.
function V:adoptPieces(entry: any,list: {any})
 local now=os.clock()
 for _,c in ipairs(list) do
  if c.parts and #c.parts>0 then
   for _,q in ipairs(c.parts) do q.part.Parent=self.fx end
   local pos=c.base.Position
   local ground=self:surfaceY(pos) or pos.Y
   local f={parts=c.parts,settled=true,base=c.base,settledAt=now,k=1,scale=1,at=now,T=0,wait=0,born=now,
    pos=pos,clear=0,axis=Vector3.xAxis,turn=0,from=pos,land=pos,hop=0,out=Vector3.xAxis,floor=ground}
   self:claim(entry,f);table.insert(self.frags,f)
  end
 end
end
-- Studio-only tally of how pieces end (shared.DigDebug), for checking in a
-- recorded Play that collectible rubble is not fading away.
local STUDIO=(function() local ok,yes=pcall(function() return game:GetService('RunService'):IsStudio() end);return ok and yes==true end)()
local function tally(why: string,f: any)
 if not STUDIO then return end
 local t=shared.DigDebug
 if not t then t={};shared.DigDebug=t end
 local key=why..(f.claimedEver and ':claimed' or ':loose')
 t[key]=(t[key] or 0)+1
 local me=Players.LocalPlayer
 if me then pcall(function() me:SetAttribute('DigDebug',game:GetService('HttpService'):JSONEncode(t)) end) end
end
function V:dropShard(f: any,why: string?)
 if why then tally(why,f) end
 f.dead=true
 for _,q in ipairs(f.parts) do q.part:Destroy() end
end
-- A loose piece stops being simulated: it is held where physics left it, so
-- it can shrink, fade or fly by hand.
function V:settle(f: any)
 f.settled=true
 local primary=f.parts[1].part
 local first=f.parts[1]
 local scaled=first.rel.Rotation+first.rel.Position*f.k
 f.base=primary.CFrame*scaled:Inverse()
 for _,q in ipairs(f.parts) do
  for _,child in ipairs(q.part:GetChildren()) do if child:IsA('WeldConstraint') or child:IsA('Weld') then child:Destroy() end end
  q.part.Anchored=true;q.part.CanCollide=false
 end
 self:solid(f)
 f.settledAt=os.clock();f.drawn=nil
 -- The rock under it is looked at afresh from here (it may not float).
 f.woke=nil;f.hitV=nil;f.restTo=nil;f.restOff=nil;f.restSeen=nil;f.restCheck=0;f.fallV=0
end
-- Rubble piles up (owner, Dec 8: "let rocks pile up and stuff"): a resting
-- piece that stays (its pile's rock) is solid to falling rubble, so a new
-- break's pieces land on the old ones and heap up (still anchored, still
-- walked through: DigRubble does not touch players). It may lie on other
-- pieces, not only on the rock (pileUnder).
V.PILE_UP=true
V.PILE_REACH=1.9 -- studs (flat) between the middles of a piece and one it may lie on
function V:solid(f: any)
 if not V.PILE_UP or not stays(f) or not self:physicsReady() then return end
 for _,q in ipairs(f.parts) do q.part.CollisionGroup='DigRubble';q.part.CanCollide=true end
end
-- The highest top of the resting rubble under a resting piece (nil: none).
function V:pileUnder(f: any): number?
 local at=f.base.Position
 local bottom=self:pieceBottom(f)
 local reach=V.PILE_REACH*V.PILE_REACH
 local best=nil
 for _,g in ipairs(self.frags) do
  if g~=f and g.settled and g.base and not g.dead and not g.parked and not g.pull and not g.flyAt and not g.hoseAt and not g.vanishing then
   local p=g.base.Position
   local dx,dz=p.X-at.X,p.Z-at.Z
   if p.Y<at.Y and dx*dx+dz*dz<reach then
    local top=-math.huge
    for _,q in ipairs(g.parts) do
     local frame=g.base*(q.rel.Rotation+q.rel.Position*g.k)
     local size=q.size*g.k
     top=math.max(top,frame.Position.Y+(math.abs(frame.RightVector.Y)*size.X+math.abs(frame.UpVector.Y)*size.Y+math.abs(frame.LookVector.Y)*size.Z)*.5)
    end
    if top<=bottom+.6 and (not best or top>best) then best=top end
   end
  end
 end
 return best
end
-- The lowest point of a resting piece (each part's box, as it lies).
function V:pieceBottom(f: any): number
 local low=math.huge
 for _,q in ipairs(f.parts) do
  local frame=f.base*(q.rel.Rotation+q.rel.Position*f.k)
  local size=q.size*f.k
  local half=(math.abs(frame.RightVector.Y)*size.X+math.abs(frame.UpVector.Y)*size.Y+math.abs(frame.LookVector.Y)*size.Z)*.5
  low=math.min(low,frame.Position.Y-half)
 end
 return low
end
-- A resting collectible piece ages with its pile (V.AGE_*); false once it
-- is gone. Shrunk about its middle it would lift off the rock, so it is
-- lowered by what its lowest point rose (and its rest on the rock with it).
-- How long this piece lies (Dec 6: DigCube.pieceLife): its own pick, never
-- past its pile's life; the first piece asked of a pile stays to its end.
function V:pieceLife(f: any): number
 local d=f.dust
 local pile=d.life or DigCube.RUBBLE_LIFE
 if DigCube.RUBBLE_KEEP then
  -- (Dec 8: every piece lies as long as its pile, which lies until it is
  -- vacuumed. A pile the server retires (too many lying) has its pieces
  -- go one after another, each its own moment in RUBBLE_SPREAD.)
  if pile>=DigCube.RUBBLE_FOREVER*.5 then return pile end
  if f.lifeFor~=pile then f.lifeFor=pile;f.life=pile-DigCube.RUBBLE_SPREAD*self.random:NextNumber() end
  return f.life
 end
 if not f.life then
  if not d.lastPiece then d.lastPiece=f;f.life=math.huge
  else f.life=DigCube.pieceLife(pile,self.random:NextNumber()) end
 end
 return math.min(f.life,pile)
end
function V:agePiece(f: any,snow: number): boolean
 local born=f.dust and f.dust.bornAt
 if not born then return true end
 local age,life=snow-born,self:pieceLife(f)
 local s=DigCube.rubbleScale(age,life)
 if s<=V.AGE_GONE then return false end
 if s>=1 and not f.kFull then return true end
 if not f.kFull then
  -- Its full height as it lies, once, when it starts to settle in.
  f.kFull=f.k
  local top=-math.huge
  for _,q in ipairs(f.parts) do
   local frame=f.base*(q.rel.Rotation+q.rel.Position*f.k)
   local size=q.size*f.k
   top=math.max(top,frame.Position.Y+(math.abs(frame.RightVector.Y)*size.X+math.abs(frame.UpVector.Y)*size.Y+math.abs(frame.LookVector.Y)*size.Z)*.5)
  end
  f.fullH=math.max(.2,top-self:pieceBottom(f));f.sunk=0
 end
 local want=f.kFull*s
 -- Settling in (DigCube.rubbleSink): its foot kept on the rock as it
 -- shrinks, and lowered by what it has sunk.
 local sink=DigCube.rubbleSink(age,life)*f.fullH
 if math.abs(f.k-want)>=V.AGE_STEP*f.kFull or sink-f.sunk>=.03 then
  local before=self:pieceBottom(f)
  f.k=want
  local drop=self:pieceBottom(f)-before+(sink-f.sunk)
  f.sunk=sink
  f.base-=Vector3.yAxis*drop
  if f.restOff then f.restOff=math.max(.1,f.restOff-drop) end
  if f.restTo then f.restTo-=drop end
 end
 return true
end
-- Live rubble: a resting piece goes back to real physics (V.LIVE_RUBBLE),
-- with a push and a turn, until it is slow again (stepShards). Refused when
-- it is busy (being vacuumed, flying to a backpack, fading), was disturbed
-- a moment ago, or WAKE_MAX pieces are already awake.
function V:wake(f: any,now: number,velocity: Vector3?,spin: Vector3?,why: string?): boolean
 if not V.LIVE_RUBBLE or f.dead or f.pull or f.flyAt or f.vanishing or not f.settled or not f.base or not stays(f) then return false end
 if now<(f.wakeAt or 0) or (self.awake or 0)>=WAKE_MAX or self:reduced() or not self:physicsReady() then return false end
 local parts=f.parts
 local primary=parts[1] and parts[1].part
 if not primary or not primary.Parent then return false end
 local k=f.k
 local physical=(f.fx and f.fx.friction) and PhysicalProperties.new(2.6,f.fx.friction,.12,1,1) or RUBBLE
 for _,q in ipairs(parts) do
  q.part.Size=q.size*k;q.part.CFrame=f.base*(q.rel.Rotation+q.rel.Position*k)
 end
 for n=2,#parts do
  local weld=Instance.new('Weld');weld.Part0=primary;weld.Part1=parts[n].part
  weld.C0=primary.CFrame:ToObjectSpace(parts[n].part.CFrame);weld.Parent=primary
  parts[n].weld=weld;parts[n].c0=weld.C0
 end
 for _,q in ipairs(parts) do
  q.part.CollisionGroup='DigRubble';q.part.CustomPhysicalProperties=physical;q.part.CanCollide=true;q.part.Anchored=false
 end
 primary.AssemblyLinearVelocity=velocity or Vector3.zero
 primary.AssemblyAngularVelocity=spin or Vector3.zero
 f.settled=false;f.loose=true;f.released=true;f.fresh=nil;f.aimed=nil;f.floatUntil=nil;f.scale=k;f.drawn=nil
 f.kFrom=nil
 f.at=now;f.life=8;f.woke=now;f.wokeEver=true;f.wakeAt=now+WAKE_AGAIN;f.vacAfter=now+WAKE_HOLD;f.hitV=nil
 -- (Only out under the whole dig counts as lost: it may roll into a deeper hole.)
 f.floor=math.min(f.floor or math.huge,self.origin.Y)
 f.restTo=nil;f.restOff=nil;f.restSeen=nil;f.restCheck=0;f.fallV=0
 self.awake=(self.awake or 0)+1
 if why then tally(why,f) end
 return true
end
-- A woken piece hits something (it lost most of its speed in one step): a
-- stone knock, lower and fuller the heavier it is.
function V:clack(f: any,now: number,hit: number)
 if not self.ctx.audio or now<(self.clackAt or 0) then return end
 self.clackAt=now+.07
 local mass=self:pullMass(f)
 local level=math.clamp(hit/22,.2,1)
 if mass>1.6 then self.ctx.audio:play('stone_land',f.pos,{level=.45+.5*level,pitch=self.random:NextNumber(.85,1)})
 else self.ctx.audio:play('gravel_clink',f.pos,{level=.3+.5*level,pitch=(1.2-.15*mass)*self.random:NextNumber(.92,1.08)}) end
end
-- How see-through a collectible piece is this step (SEE_*): eased toward
-- SEE_CLEAR while it hides you from the camera, and back to solid after.
function V:seeThrough(f: any,dt: number): number
 local target=0
 local eye,me=self.seeEye,self.seeMe
 local p=f.pos
 if (V.SEE_RUBBLE or (V.SEE_IN_PIT and self.inPit)) and eye and me and p and not f.pull then
  local seg=me-eye
  local len2=seg:Dot(seg)
  if len2>1 then
   local t=(p-eye):Dot(seg)/len2
   if t>.04 and t<1.02 and (eye+seg*math.min(t,1)-p).Magnitude<SEE_LINE then target=SEE_CLEAR end
  end
 end
 local have=f.see or 0
 if have~=target then
  local step=SEE_CLEAR*dt/SEE_EASE
  have=target>have and math.min(target,have+step) or math.max(target,have-step)
  f.see=have
 end
 return have
end
-- The pile slumps: the vacuum has pulled `f` out of it, and the nearest
-- pieces resting round and over it lose their footing. Each tips toward
-- the gap and tumbles; the heavier, the less.
function V:slump(f: any,now: number)
 if not V.LIVE_RUBBLE or not f.base or (self.awake or 0)>=WAKE_MAX then return end
 local at=f.base.Position
 local near={}
 for _,g in ipairs(self.frags) do
  if g~=f and not g.parked and g.settled and g.base and not g.pull and not g.dead and not g.flyAt and now>=(g.wakeAt or 0) then
   local d=g.base.Position-at
   local flat=math.sqrt(d.X*d.X+d.Z*d.Z)
   if flat<SLUMP_REACH and d.Y>-1.2 and d.Y<7 then table.insert(near,{g=g,d=d,flat=flat}) end
  end
 end
 if #near==0 then return end
 table.sort(near,function(a,b) return a.flat<b.flat end)
 local r=self.random
 local woken=0
 for _,e in ipairs(near) do
  local toward=e.flat>.05 and Vector3.new(-e.d.X,0,-e.d.Z)/e.flat or Vector3.zero
  local ease=1/math.sqrt(self:pullMass(e.g))
  local v=toward*r:NextNumber(1.5,4)*ease+Vector3.yAxis*r:NextNumber(.5,2.5)
  local spin=Vector3.yAxis:Cross(toward)*r:NextNumber(1.5,4)*ease+r:NextUnitVector()*.8
  if self:wake(e.g,now,v,spin,'woke-slump') then
   woken+=1
   if woken>=SLUMP_MOST then break end
  end
 end
end

-- Cracks free: welded into one piece, a small pop up and out, a spin, then
-- gravity. Thrown and tipped away from where the hit came from (owner, Nov
-- 22), so it is clear what cracked it: out from that point, rolling outward
-- about the axis across that direction, plus a little tumble. An upward pop
-- first, so it reads as knocked loose (owner, Nov 22). The role's ranges.
function V:releaseShard(f: any)
 f.released=true;f.kFrom=f.k
 local range=V.RUBBLE_REST_SCALE
 f.restScale=type(range)=='table' and self.random:NextNumber(range[1],range[2]) or range
 if self.random:NextNumber()>=V.RUBBLE_SMALL then f.restScale=1 end
 local fx=f.fx or ROLE_FX.L.rubble
 local parts=f.parts
 local primary=parts[1].part
 for n=2,#parts do
  -- A Weld (not a constraint) so the piece can shrink while it tumbles:
  -- its offsets are scaled with the parts (stepShards).
  local weld=Instance.new('Weld');weld.Part0=primary;weld.Part1=parts[n].part
  weld.C0=primary.CFrame:ToObjectSpace(parts[n].part.CFrame);weld.Parent=primary
  parts[n].weld=weld;parts[n].c0=weld.C0
 end
 for _,q in ipairs(parts) do q.part.Anchored=false end
 local r=self.random
 primary.CFrame+=Vector3.yAxis*.12
 if f.pebble then
  -- A light chip: far higher than the chunks, a little wider, spinning fast.
  for _,q in ipairs(parts) do q.part.Transparency=0;q.part.CanCollide=true end
  f.clear=0
  local boost=DEBRIS_UP*DEBRIS_NEAR -- light: always the strongest throw
  local lift=math.min(PEBBLE_UP_MAX*boost,math.max(fx.up[2],PEBBLE_UP_MIN)*r:NextNumber(PEBBLE_UP[1],PEBBLE_UP[2])*boost)
  if AIMED[f.pattern or 'plain'] then
   -- Over the aimed chunks' highest arc: 3.5x its rise (about 1.9x the speed).
   local g=(workspace.Gravity and workspace.Gravity>0) and workspace.Gravity or 196.2
   local pos=primary.Position
   local landY=self:surfaceY(pos) or (self.origin.Y+self.cube.height)
   local base=math.min(pos.Y,f.floor or pos.Y) -- from its chunk's foot
   local rise=math.max(pos.Y,landY)+math.clamp((fx.up[1]+fx.up[2])*.5/9,DEBRIS_APEX[1],DEBRIS_APEX[2])*1.25*DEBRIS_NEAR-base
   lift=math.max(lift,math.sqrt(2*g*3.5*math.max(rise,.05)))
  end
  -- (The pickaxe's chips stay low: ROLE_FX.S.)
  if fx.pebbleUp then lift=r:NextNumber(fx.pebbleUp[1],fx.pebbleUp[2]) end
  local side=f.out+Vector3.new(r:NextNumber(-.5,.5),0,r:NextNumber(-.5,.5))
  side=side.Magnitude>.05 and side.Unit or f.out
  primary.AssemblyLinearVelocity=side*r:NextNumber(3,7)+Vector3.yAxis*lift
  local spin=Vector3.new(r:NextNumber(-1,1),r:NextNumber(-1,1),r:NextNumber(-1,1))
  primary.AssemblyAngularVelocity=(spin.Magnitude>.05 and spin.Unit or Vector3.xAxis)*r:NextNumber(12,22)
  return
 end
 if fx.classic then
  -- Cracks free: a small pop up and out, a random tumble, then gravity.
  primary.AssemblyLinearVelocity=f.out*r:NextNumber(fx.out[1],fx.out[2])+Vector3.yAxis*r:NextNumber(fx.up[1],fx.up[2])
  primary.AssemblyAngularVelocity=Vector3.new(r:NextNumber(-9,9),r:NextNumber(-5,5),r:NextNumber(-9,9))
  return
 end
 -- Further, by real velocity (DEBRIS_*): stronger by the beam.
 local throw=DEBRIS_THROW*(f.near or 1)
 local up=DEBRIS_UP*(f.near or 1)
 primary.AssemblyLinearVelocity=f.out*r:NextNumber(fx.out[1],fx.out[2])*throw+Vector3.yAxis*r:NextNumber(fx.up[1],fx.up[2])*up
 local pattern=f.pattern
 if pattern=='jet' then
  -- All down one line, like the lance blew through it.
  primary.AssemblyLinearVelocity=f.jet*r:NextNumber(fx.out[1],fx.out[2])*throw+f.out*r:NextNumber(0,3)+Vector3.yAxis*r:NextNumber(fx.up[1],fx.up[2])*up
 elseif pattern=='crumble' then
  -- No throw: it just falls apart where it was.
  primary.CFrame-=Vector3.yAxis*.12
  primary.AssemblyLinearVelocity=Vector3.new(r:NextNumber(-1,1),-r:NextNumber(0,2),r:NextNumber(-1,1))
 elseif pattern=='levitate' then
  -- Lifted and held up, then slammed down (stepShards).
  f.floatUntil=os.clock()+r:NextNumber(.45,.7);f.slam=true
 elseif pattern=='shatter' then
  local away=(f.out+Vector3.new(r:NextNumber(-.6,.6),0,r:NextNumber(-.6,.6))).Unit
  primary.AssemblyLinearVelocity=away*r:NextNumber(fx.out[1],fx.out[2])+Vector3.yAxis*r:NextNumber(fx.up[1],fx.up[2])
 end
 if AIMED[pattern or 'plain'] then self:aimShard(f,primary,fx) end
 local roll=Vector3.yAxis:Cross(f.out)
 local w=fx.spin[2]*.25
 primary.AssemblyAngularVelocity=roll*r:NextNumber(fx.spin[1],fx.spin[2])+Vector3.new(r:NextNumber(-w,w),r:NextNumber(-w,w),r:NextNumber(-w,w))
 if pattern=='shatter' or pattern=='blast' then
  primary.AssemblyAngularVelocity=Vector3.new(r:NextNumber(-1,1),r:NextNumber(-1,1),r:NextNumber(-1,1)).Unit*r:NextNumber(fx.spin[1],fx.spin[2])
 end
 -- A split half (SPLIT_*): it turns open about its hinge and is pushed off
 -- its own side as it flies, so the crack reads in the throw itself.
 if f.char and f.char.start and pattern~='crumble' and pattern~='levitate' and pattern~='column' then
  primary.AssemblyAngularVelocity=f.char.axis*r:NextNumber(SPLIT_SPIN[1],SPLIT_SPIN[2])
   +Vector3.new(r:NextNumber(-1.5,1.5),r:NextNumber(-1.5,1.5),r:NextNumber(-1.5,1.5))
  primary.AssemblyLinearVelocity+=f.char.out*r:NextNumber(SPLIT_PUSH[1],SPLIT_PUSH[2])
 end
 if fx.float then f.floatUntil=os.clock()+fx.float end
 -- What the attack left on the rock flies with it (smoke, embers, dust).
 if fx.trail and not self:reduced() then
  self.trailCount=self.trailCount or {}
  for i,spec in ipairs(fx.trail) do
   local key=tostring(fx)..i
   local n=self.trailCount[key] or 0
   if n<(spec.most or 8) then
    self.trailCount[key]=n+1
    local e=specEmitter(primary,spec);e.Enabled=true
    task.delay(spec.stop or 1.2,function()
     e.Enabled=false
     if self.trailCount[key] then self.trailCount[key]=math.max(0,self.trailCount[key]-1) end
    end)
   end
  end
 end
end
-- Held in place before the release: a Singularity piece pulls toward the
-- middle (it starts smaller), a Resonator piece shivers.
function V:charPose(f: any,now: number): any
 local h=f.char
 local age=now-f.born-(h.start or 0)
 local open=1-(1-math.clamp(age/math.min(CHAR_OPEN,f.fx and f.fx.quick or CHAR_OPEN),0,1))^3
 local settle=math.clamp((age-CHAR_OPEN)/.38,0,1)
 local angle=open*h.angle+settle*.10
 if self:reduced() then angle=h.angle;open=1 end
 return CFrame.new(h.hinge+h.out*(open*h.gap))*CFrame.fromAxisAngle(h.axis,angle)*CFrame.new(-h.hinge)
end
function V:prePose(f: any,now: number)
 local fx=f.fx
 if f.char then
  -- Both halves fall open around their shared foot, rigid, before they crack.
  local frame=self:charPose(f,now)*CFrame.new(f.from)
  for _,q in ipairs(f.parts) do q.part.CFrame=frame*(q.rel.Rotation+q.rel.Position*f.k) end
  return
 end
 local e=math.clamp((now-f.born)/math.max(f.at-f.born,.01),0,1)
 local pos=f.from
 if fx.implode then pos=f.from:Lerp(Vector3.new(f.center.X,f.from.Y,f.center.Z),.4*(1-(1-e)^2)) end
 if fx.jitter and not self:reduced() then
  pos+=Vector3.new(self.random:NextNumber(-.08,.08),self.random:NextNumber(-.04,.04),self.random:NextNumber(-.08,.08))
 end
 if not self:reduced() then pos+=rippleLift(f,now) end
 local frame=CFrame.new(pos)
 for _,q in ipairs(f.parts) do q.part.CFrame=frame*(q.rel.Rotation+q.rel.Position*f.k) end
end
function V:stepSinks(now: number)
 for i=#self.sinks,1,-1 do
  local sink=self.sinks[i]
  if now>=sink.nextAt then
   local lowest,lowY=nil,math.huge
   for _,f in ipairs(sink.frags) do
    if not f.dead and not f.vanishing and not (f.loose and (f.shrinkAt or not f.released or f.settled)) and not stays(f) then
     local y=f.parts[1] and f.parts[1].part.Position.Y or math.huge
     if y<lowY then lowest,lowY=f,y end
    end
   end
   if not lowest then table.remove(self.sinks,i)
   else
    lowest.vanishing=true
    -- A loose piece keeps tumbling; its turn in the pile starts its shrink.
    if lowest.loose then lowest.shrinkAt=now
    else lowest.settledAt=now;lowest.fadeT=RUBBLE_VANISH end
    sink.nextAt=now+RUBBLE_STEP
   end
  end
 end
end
function V:stepShards(now: number)
 self:stepSinks(now)
 local snow=workspace:GetServerTimeNow() -- piles age on the server's clock (agePiece)
 local awake=0
 local dt=math.clamp(now-(self.shardStep or now),0,.1);self.shardStep=now
 for i=#self.floors,1,-1 do
  local floor=self.floors[i]
  if now>=floor.untilAt then floor.part:Destroy();table.remove(self.floors,i) end
 end
 for i=#self.frags,1,-1 do
  local f=self.frags[i]
  if f.parked then
   -- Set aside (countResting): it goes when its pile has aged out or gone.
   if not stays(f) or DigCube.rubbleScale(snow-(f.dust.bornAt or snow),self:pieceLife(f))<=V.AGE_GONE then self:dropShard(f,'aged');table.remove(self.frags,i) end
   continue
  end
  local t=now-f.at
  local k=f.k
  local clear=0
  local frame
  if f.hot then
   -- Molten rock cooling to its scorched tone.
   local u=math.clamp((now-f.hot.at)/1.6,0,1)
   local color=f.hot.from:Lerp(f.hot.to,u)
   for _,q in ipairs(f.parts) do q.part.Color=color end
   if u>=1 then f.hot=nil end
  end
  if f.hidden then
   -- A light chip stays out of sight until its chunk lets go.
   if t<0 then continue end
   f.hidden=nil
   if not f.loose then for _,q in ipairs(f.parts) do q.part.Transparency=0 end;f.clear=0 end
  end
  if f.loose and not f.settled then
   local primary=f.parts[1].part
   if t<0 and f.pre then self:prePose(f,now) end
   if t>=0 and not f.released and f.rockAt then
    -- (Its cell's rock still stands: it waits, PICK_WAIT.)
    if now-f.born<V.PICK_WAIT and self:rockStands(f.rockAt) then continue end
    f.rockAt=nil
   end
   if t>=0 and not f.released then self:releaseShard(f) end
   -- Bubbler: the pieces float up for a moment before they fall.
   if f.floatUntil and now<f.floatUntil and primary.Parent then
    local v=primary.AssemblyLinearVelocity
    primary.AssemblyLinearVelocity=Vector3.new(v.X*.9,f.slam and 4 or 2.5,v.Z*.9)
   elseif f.slam and not f.slammed and f.floatUntil and primary.Parent then
    -- Ramiel: the lifted rock is hurled down.
    f.slammed=true
    local v=primary.AssemblyLinearVelocity
    primary.AssemblyLinearVelocity=Vector3.new(v.X*.4,-48,v.Z*.4)
   end
   f.pos=primary.Position
   if f.kFrom and (f.restScale or 1)<1 and f.fx and f.fx.classic and not f.pebble and not f.shrinkAt and t>=0 then
    -- It crumbles as it tumbles (RUBBLE_REST_SCALE), welds and all.
    local u=math.clamp((t-CRUMBLE[1])/(CRUMBLE[2]-CRUMBLE[1]),0,1)
    local want=f.kFrom*(1-(1-f.restScale)*u*u*(3-2*u))
    if math.abs(want-f.k)>1e-4 then
     local ratio=want/f.kFrom
     for n,q in ipairs(f.parts) do
      q.part.Size=q.size*want
      if n>1 and q.weld and q.c0 then q.weld.C0=q.c0.Rotation+q.c0.Position*ratio end
     end
     f.k=want;f.scale=want
    end
   end
   if f.fresh and primary.Parent and primary.AssemblyLinearVelocity.Y<0 then
    -- Falling now: it collides again and lands on the rock.
    f.fresh=nil
    for _,q in ipairs(f.parts) do q.part.CollisionGroup='DigRubble' end
   end
   if primary.Position.Y<f.floor-8 or not primary.Parent then self:dropShard(f,'fell');table.remove(self.frags,i);continue end
   if t>=f.life or (f.flyAt and now>=f.flyAt) or (f.hoseAt and now>=f.hoseAt) then self:settle(f)
   else
    -- Owner, Nov 23: "a mix between the two rock debris systems, the timed
    -- one and the velocity one". Each piece keeps tumbling and starts to
    -- shrink at whichever comes first: it slows under RUBBLE_SLOW (velocity,
    -- just before it would stop), or its turn in the timed pile clear
    -- (stepSinks: from RUBBLE_REST, lowest first, one every RUBBLE_STEP).
    -- 2.8 s at the latest.
    if f.released and stays(f) and V.TOUCH_RUBBLE and not f.shrinkAt then
     -- Touch rubble comes to rest once it has landed (or by REST_BY).
     local speed=primary.AssemblyLinearVelocity.Magnitude
     local see=self:seeThrough(f,dt)
     if see~=f.clear then
      for _,q in ipairs(f.parts) do q.part.Transparency=see end
      f.clear=see
     end
     if f.woke then
      -- Woken rubble: a knock when it lands, and it rests as soon as it is
      -- slow and has stopped turning (WAKE_REST).
      awake+=1
      if f.hitV and f.hitV-speed>5 and t>.06 then self:clack(f,now,f.hitV-speed) end
      f.hitV=speed
      if (t>WAKE_REST[1] and speed<REST_SPEED and primary.AssemblyAngularVelocity.Magnitude<WAKE_SPIN) or t>WAKE_REST[2] then self:settle(f) end
     elseif (t>RUBBLE_SETTLE+.4 and speed<REST_SPEED) or t>REST_BY then self:settle(f) end
    elseif f.released and not stays(f) then
     if not f.shrinkAt then
      local speed=primary.AssemblyLinearVelocity.Magnitude
      -- (Classic rubble rests in the hole until its turn in the pile clear.)
      local classic=f.fx and f.fx.classic
      -- (Dec 8: a stray classic piece, one no pile claimed, lies its own
      -- while, V.STRAY, not all of a break's together at 6 s.)
      if classic and not f.strayFor then f.strayFor=V.STRAY[1]+(V.STRAY[2]-V.STRAY[1])*self.random:NextNumber() end
      if (not classic and t>RUBBLE_SETTLE and speed<RUBBLE_SLOW and not f.fresh) or t>(classic and f.strayFor or 2.8) then f.shrinkAt=now;f.vanishing=true end
     end
     if f.shrinkAt then
      local u=math.clamp((now-f.shrinkAt)/RUBBLE_SHRINK,0,1)
      if u>=1 then self:dropShard(f,'shrunk');table.remove(self.frags,i);continue end
      local e=u*u*(3-2*u)
      local s=1-.9*e
      local crumbled=f.kFrom and f.k/f.kFrom or 1
      for n,q in ipairs(f.parts) do
       q.part.Size=q.size*f.k*s
       if n>1 and q.weld and q.c0 then q.weld.C0=q.c0.Rotation+q.c0.Position*(s*crumbled) end
      end
      if u>.75 then
       local clear=(u-.75)/.25
       for _,q in ipairs(f.parts) do q.part.Transparency=clear end
      end
     end
    end
    continue
   end
  end
  if f.pull and now>=f.pull then
   local state,pframe,pk=self:stepPull(f,now)
   if state=='gone' then self:dropShard(f,'vacuumed');table.remove(self.frags,i);continue end
   frame=pframe;k=pk
  elseif f.hoseAt and now>=f.hoseAt then
   -- Up a vacuum drone's hose (HelperView sets V.HOSES[key].mouth): a hop
   -- loose, then sucked in faster and faster, spinning, shrinking at the end.
   local hose=V.HOSES[f.hoseKey]
   local target=hose and hose.mouth or (f.flyFrom+Vector3.yAxis*4)
   if not f.flyDur then
    local dist=(target-f.flyFrom).Magnitude
    f.flyDur=math.clamp(.42+dist*.03,.42,.8)
    f.flyLift=Vector3.yAxis*self.random:NextNumber(.8,1.6)
    f.flySpin=self.random:NextUnitVector()
   end
   local u=math.clamp((now-f.hoseAt)/f.flyDur,0,1)
   if u>=1 then
    local part=f.parts[1] and f.parts[1].part
    if hose and V.onHose then V.onHose(f.hoseKey,part and part.Color or SHARD_DARK,target) end
    self:dropShard(f,'hosed');table.remove(self.frags,i);continue
   end
   local POP=.22
   local pos
   if u<POP then
    pos=f.flyFrom+f.flyLift*(1-(1-u/POP)^2)
    k=f.flyK or f.k
   else
    local s2=(u-POP)/(1-POP)
    local g=s2*s2*(.3+.7*s2)
    pos=(f.flyFrom+f.flyLift):Lerp(target,g)
    k=(f.flyK or f.k)*(1-.7*s2*s2)
   end
   frame=CFrame.new(pos)*(f.base and f.base.Rotation or CFrame.identity)*CFrame.fromAxisAngle(f.flySpin,u*u*10)
  elseif f.flyAt and now>=f.flyAt then
   local target=self:rubbleTarget(f.dust and f.dust.owner)
   if not f.flyDur then
    -- Owner, Nov 23: "WAY more satisfying". A pop up and out, a beat at the
    -- top, then sucked in faster and faster, spinning, into the backpack.
    local dist=target and (target-f.flyFrom).Magnitude or 10
    f.flyDur=math.clamp(.36+dist*.012,.36,.62)
    local side=self.random:NextUnitVector()
    f.flyLift=Vector3.yAxis*self.random:NextNumber(1.8,3.2)+Vector3.new(side.X,0,side.Z)*self.random:NextNumber(.6,1.8)
    f.flySpin=self.random:NextUnitVector()
   end
   local u=math.clamp((now-f.flyAt)/f.flyDur,0,1)
   if not target or u>=1 then
    if target then self:rubbleArrive(f,target,now) end
    self:dropShard(f,'bagged');table.remove(self.frags,i);continue
   end
   local POP=.28
   local pos
   if u<POP then
    local o=1-(1-u/POP)^3
    pos=f.flyFrom+f.flyLift*o
    k=(f.flyK or f.k)*(1+.2*math.sin(u/POP*math.pi))
   else
    local s=(u-POP)/(1-POP)
    local g=s*s*(.4+.6*s)
    local top=f.flyFrom+f.flyLift
    pos=top:Lerp(target,g)+Vector3.yAxis*math.sin(s*math.pi)*.7*(1-s)
    k=(f.flyK or f.k)*(1-.8*s*s)
   end
   local spin=(f.base and f.base.Rotation or CFrame.fromAxisAngle(f.axis,f.turn))*CFrame.fromAxisAngle(f.flySpin,u*u*16)
   frame=CFrame.new(pos)*spin
  else
   local age
   if f.settled then
    frame=f.base;age=now-f.settledAt
   elseif t>0 then
    local q=math.clamp(t/f.T,0,1)
    -- A small jolt up as it cracks free, then it is pushed down and tips over.
    local pos=f.from:Lerp(f.land,q*q)+Vector3.yAxis*(f.hop*4*q*(1-q)*(1-q))+rippleLift(f,now)*(1-q)
    frame=CFrame.new(pos)*CFrame.fromAxisAngle(f.axis,f.turn*(1-(1-q)^2))
    -- Hand-animated char halves tumble on from where they fell open.
    if f.char then frame=self:charPose(f,f.at)*frame end
    age=t-f.T-f.wait
   elseif f.char then
    frame=self:charPose(f,now)*CFrame.new(f.from);age=-1
   else
    frame=CFrame.new(f.from+rippleLift(f,now));age=-1
   end
   if stays(f) then
    -- The pebble left to collect (touch rubble keeps its size and drops
    -- with the rock under it).
    if V.TOUCH_RUBBLE then
     if f.settled then
      self:restOnRock(f,now)
      -- (Woken by the rock going from under it: physics has it from here.)
      if not f.settled then continue end
      -- It shrinks with its pile's age (V.AGE_*) and is gone at the end.
      if not self:agePiece(f,snow) then self:dropShard(f,'aged');table.remove(self.frags,i);continue end
      k=f.k
      frame=f.base
      local nudge=self:rubbleEager(f,now)
      if nudge then frame=frame+nudge end
     elseif age>0 and f.dust.bornAt then
      -- (Drawn by hand, without the rubble collision groups: it never
      -- rests, so it shrinks where it lies.)
      local s=DigCube.rubbleScale(snow-f.dust.bornAt,self:pieceLife(f))
      if s<=V.AGE_GONE then self:dropShard(f,'aged');table.remove(self.frags,i);continue end
      k=f.k*math.ceil(s/V.AGE_STEP)*V.AGE_STEP
     end
     clear=self:seeThrough(f,dt)
    else k=f.k*(1-.55*math.clamp(age/SHARD_FADE,0,1)) end
   elseif age>0 then
    local fade=math.clamp(age/(f.fadeT or SHARD_FADE),0,1)
    k=f.k*(1-.75*fade);clear=fade*fade
    if fade>=1 then self:dropShard(f,f.dust and 'faded-in-pile' or 'faded');table.remove(self.frags,i);continue end
   end
  end
  f.pos=frame.Position
  local resize=k~=f.scale
  f.scale=k
  -- A piece that has neither moved nor shrunk since it was last drawn is
  -- left as it is (a resting pile used to be rewritten part by part every
  -- frame: the lag of running round breaking rock, owner, Nov 28).
  local move=resize or frame~=f.drawn
  f.drawn=frame
  for _,q in ipairs(f.parts) do
   if resize then q.part.Size=q.size*k end
   if clear~=f.clear then q.part.Transparency=clear end
   if move then q.part.CFrame=frame*(q.rel.Rotation+q.rel.Position*k) end
  end
  f.clear=clear
 end
 self.awake=awake
end

-- A break plays one beat, the breaking role's (ROLE_FX):
--  * a frame pause first (your own breaks only): the piece flashes in the
--    role's color and holds for the role's few frames before anything moves
--  * then, together: the role's sounds, the camera hit, up to five 3D streak
--    boxes, the role's contact (ring and particles) and a dim light; the
--    shards (the real rock) fly the role's way.
-- A piece that breaks before the last (a terrace stage) is a small beat.
-- Shorter (owner, Nov 22: the pause was too long): about 5-8 frames is a
-- medium hit; past ~20 reads as a bug.
local HOLD_PIECE,HOLD_SPLIT,HOLD_HEAVY,HOLD_GEM=1/60,2/60,3/60,6/60
-- Owner, Nov 23 (night): "remove screen freeze for breaking normal rocks".
-- false: a plain rock break (no gem) neither pauses nor freezes the screen;
-- gems, ore veins and sealed gems keep their hold. true brings it back.
V.NORMAL_ROCK_FREEZE=false
local HOLD_GEODE_FRAMES=4 -- the full-game freeze after you land on a sealed gem (the first of a combo)
-- How hard a gem opening hits, by its place in a midair combo: the first is
-- toned down (owner, Nov 22), each next one more.
local function comboPower(n: number): number return math.min(1.4,.45+.27*(n-1)) end
local FLASH=Color3.fromRGB(255,249,216)
local FLASH_FADE=.2
-- Every break lights the whole segment that is coming out in the color of
-- the drone that cut it (white-hot if unknown), so it is clear exactly what
-- is being removed; it holds through the frame pause, then fades over the
-- rubble.
-- The rock a break takes out, as {poly,y0,y1} parts.
function V:opParts(op: any): {any}
 if op.parts then return op.parts end
 local out={}
 for _,id in ipairs(op.cells) do
  local c=self.cube.cells[id]
  if c then table.insert(out,{poly=c.poly,y0=c.y0,y1=c.y1,cell=id}) end
 end
 return out
end
-- `glow`: your own full breaks and gems get a slightly stronger flash. No
-- Neon: with the bloom it read as a flashbang (owner, Nov 22).
function V:flash(op: any,now: number,holdUntil: number,color: Color3,glow: boolean?)
 local o=self.origin
 local parts={}
 local base=glow and .3 or .45
 for n,c in ipairs(self:opParts(op)) do
  if n>16 then break end
  for _,w in ipairs(DigCube.polyWedges(DigCube.grown(c.poly,.06),c.y0+.02,c.y1+.08)) do
   local part=fxPart(self.fx,'DigBreakFlash',color,'WedgePart');part.Transparency=base
   part.Size=Vector3.new(w.size[1],w.size[2],w.size[3])
   part.CFrame=CFrame.fromMatrix(o+Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
    Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
   table.insert(parts,part)
  end
 end
 table.insert(self.flashes,{parts=parts,base=base,holdUntil=holdUntil,untilAt=holdUntil+FLASH_FADE})
end
-- Light does the popping instead of more particles: a short colored point
-- light where something breaks lights up the pit walls around it. Pooled.
local LIGHT_MAX=6
-- Owner, Nov 22: the first pass was "like a flashbang". Every break light
-- is scaled down and capped.
local LIGHT_SCALE,LIGHT_PEAK=.22,1.6
function V:lightFlash(at: Vector3,color: Color3,range: number,brightness: number,life: number)
 if self:reduced() then return end
 self.lights=self.lights or {}
 local entry
 if #self.lights>=LIGHT_MAX then entry=table.remove(self.lights,1)
 else
  local anchor=fxPart(self.fx,'DigBreakLight',color);anchor.Transparency=1;anchor.Size=Vector3.one*.05
  local light=Instance.new('PointLight');light.Shadows=false;light.Parent=anchor
  entry={anchor=anchor,light=light}
 end
 entry.anchor.Position=at;entry.light.Color=color;entry.light.Range=range;entry.light.Enabled=true
 entry.peak=math.min(brightness*LIGHT_SCALE,LIGHT_PEAK);entry.at=os.clock();entry.life=life;entry.light.Brightness=entry.peak
 table.insert(self.lights,entry)
end
function V:stepLights(now: number)
 for _,entry in ipairs(self.lights or {}) do
  local t=(now-entry.at)/entry.life
  if t>=1 then
   if entry.light.Enabled then entry.light.Enabled=false end
  else
   -- A fast attack is the flash itself; the light then eases out.
   entry.light.Brightness=entry.peak*(1-t)^2
  end
 end
end
function V:stepHolds(now: number)
 for i=#self.flashes,1,-1 do
  local f=self.flashes[i]
  if now>=f.untilAt then
   for _,part in ipairs(f.parts) do part:Destroy() end
   table.remove(self.flashes,i)
  elseif now>f.holdUntil then
   local fade=(now-f.holdUntil)/FLASH_FADE
   for _,part in ipairs(f.parts) do part.Transparency=f.base+(1-f.base)*fade*fade end
  end
 end
 for i=#self.pending,1,-1 do
  local e=self.pending[i]
  if now>=e.at then table.remove(self.pending,i);e.run() end
 end
end
-- Stage cracks, the way the reference rocks do it: no drawn lines. A Mining
-- Away rock darkens while the laser works on it, then cracks: it shrinks a
-- step and turns, and its color comes back. Here the piece about to break is
-- drawn as its own prisms over the rock. It darkens with damage, and late in
-- its share of the work (CRACK_POP) it pops loose: it lifts out of the rock,
-- tilts and turns a little, casting a real shadow, its color snaps back, and
-- the crack plays with chips. Then it strains (a growing jitter) until it
-- breaks off. Each role works it its own way (ROLE_FX proxy).
local CRACK_STEPS=2 -- per stage: one crack, then it breaks out
local CRACK_POP=.85 -- the crack comes late in each piece's share of the work, so it strains, then breaks
local CRACK_SHADE=.34 -- darkest just before a crack (the reference's shade curve)
local MINING_MARK=.4 -- share of a role's darkening shown as soon as a piece is being cut
local CRACK_LIFT={0,.28,.62} -- studs out of the rock at each stage
local CRACK_TURN={0,.06,.13} -- radians of turn at each stage
local CRACK_TIP={0,.025,.055} -- radians of tilt at each stage
local CRACK_JOLT=.2 -- seconds of the pop and settle
-- Frantic before the break (owner, Nov 23: "make the rock jittering under the
-- laser animation get more frantic as it gets closer to BREAKING, not just
-- the next stage, and make it more frantic, and also somewhat radial"): by
-- the whole piece's progress to its final break, only while it is mined.
-- The chunks shove radially out from the hit (RockChunks frantic) at a
-- frame rate climbing to FRANTIC_FPS, and the whole piece shakes harder and
-- faster.
local FRANTIC_AMP=.34 -- studs, chunk shove just before the break
local FRANTIC_FPS={10,30} -- chunk stop-motion rate, start to break
local FRANTIC_SHAKE={.008,.11} -- studs, whole-piece shake, start to break
local FRANTIC_HZ={28,70} -- whole-piece shake rate, start to break
local FRANTIC_POW=1.7 -- how late it builds (higher: more of it at the end)
-- Readable targets (owner, Nov 23: "the old one was good because there were
-- clear standout targets"): the piece a drone is working stands up out of
-- the rock, with its own silhouette and shadow, outlined and lightly tinted
-- in the drone's color (this supersedes the Nov 22 rock-colored outline).
-- Only while it is actually being mined (owner, Nov 23: "the raise should
-- only happen during mining, same with the full highlight, which should
-- also be toned down"): charging or travelling, the piece sits flush with
-- no highlight; both ease in and out over TARGET_RISE.
local TARGET_RAISE=0 -- studs the target stands proud while mined (owner, Nov 23: "remove the visual cell raise"; was .55)
local TARGET_RISE=.18 -- seconds to rise or settle
local TARGET_FILL={own=.84,other=1} -- highlight fill transparency while mined (own .9 before Nov 23 evening: hard to see what is mined)
local TARGET_LINE={own=.2,other=.65} -- outline transparency while mined (pulses brighter; .45/.8 before)
local TARGET_HIGHLIGHTS=24 -- Roblox draws at most 31 Highlights; leave room
-- Owner, Nov 23 (night), a test: "also test removing the outline and wash of
-- rocks being mined". false: no outline and no tint on the piece a drone is
-- cutting (it still darkens and shakes as it is cut). true brings them back.
V.TARGET_HIGHLIGHT=false
local BLACK=Color3.new(0,0,0)
function V:crackIndex(job: any,progress: number): (number,number)
 local prev=0
 for k,piece in ipairs(job.pieces) do
  if progress<piece.at then
   local f=(progress-prev)/math.max(piece.at-prev,1e-6)
   -- One crack per piece, late (CRACK_POP): darkens, pops loose, strains.
   local s=f>=CRACK_POP and 1 or 0
   local within=s==0 and f/CRACK_POP or (f-CRACK_POP)/(1-CRACK_POP)
   return (k-1)*CRACK_STEPS+s,within
  end
  prev=piece.at
 end
 return #job.pieces*CRACK_STEPS,0
end
function V:dropProxy(proxy: any)
 if proxy.dead then return end
 proxy.dead=true
 if proxy.highlight then self.targetHighlights=math.max(0,(self.targetHighlights or 0)-1) end
 if proxy.mesh then RockChunks.destroy(proxy.mesh);proxy.mesh=nil end
 proxy.model:Destroy()
 if proxy.aux then proxy.aux:Destroy() end
 for _,id in ipairs(proxy.ids) do if self.crackCells[id]==proxy then self.crackCells[id]=nil end end
end
function V:clearCrack(id: number)
 local proxy=self.crackCells[id]
 if proxy then self:dropProxy(proxy) end
end
function V:clearCracks()
 for _,job in pairs(self.cracks) do if job.proxy then self:dropProxy(job.proxy) end end
 self.cracks={};self.crackCells={}
end
-- The piece, slightly grown so it covers the carved rock. Every role's hole
-- is carved ahead now (the server cuts the piece a moment before its break,
-- owner Nov 22: no gap between the break and the rubble), so every piece is
-- grown to cover the cut and gets an invisible static copy the player stands
-- on until the break. Drawn as animated rock chunks (RockChunks: plain parts
-- moved by CFrame, rippling and popping); the old wedge prisms are the
-- fallback when a piece has no chunk.
-- Grown past the carved-ahead cut's own reach (owner, Nov 28: "flash,
-- disruption, z fighting"): the cut is the cell grown CARVE_OVERLAP plus .08
-- of wedge padding (DigCube.prismWedges), and at .3 a thin open strip showed
-- round every worked piece as dark lines. Now its whole rim is covered.
local PROXY_GROW=DigCube.CARVE_OVERLAP+.14
-- Its top stands this far over the rock's (owner, Nov 28: "z fighting" at a
-- first dig): at .03 it lay in the very plane of the biome skin slabs on the
-- rock's top (DigCube.SKIN_LIFT), the two colours fighting where the piece
-- was grown over its neighbours.
local PROXY_TOP=DigCube.SKIN_LIFT+.05
-- The pickaxe's cell (owner, Nov 29: "fix the z fighting when you first
-- start hand mining"). Its hole is never carved ahead (it breaks on the
-- last blow), so it needs no rim over its neighbours: grown over them, its
-- top lay .05 over their biome skins and its shake and chunk pops dipped
-- through that (the flicker on the very first blow). Now it is the cell
-- itself (a hair wider, so an open side is not shared) and clearly proud
-- of the ground, and nothing in a piece's shake moves it down.
local SHOVEL_GROW=.06
local SHOVEL_TOP=DigCube.SKIN_LIFT+.06 -- (.12 before Dec 6: the cell jumped proud of the ground on its first blow)
local function proxyTop(code: string?): number return code=='S' and SHOVEL_TOP or PROXY_TOP end
function V:proxyWedges(proxy: any,shapes: {any})
 local o=self.origin
 for _,c in ipairs(shapes) do
  for _,w in ipairs(DigCube.polyWedges(c.grown,c.y0+.02,c.y1+proxyTop(proxy.code))) do
   local part=fxPart(proxy.model,'DigCrack',c.stone,'WedgePart')
   part.CastShadow=true;part.Material=ROCK;part.MaterialVariant=ROCK_VARIANT
   groundPiece(part,DigCube.groundKind(o.X+w.pos[1],o.Z+w.pos[3]))
   part.Size=Vector3.new(w.size[1],w.size[2],w.size[3])
   part.CFrame=CFrame.fromMatrix(o+Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
    Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
   table.insert(proxy.parts,{part=part,stone=c.stone,size=part.Size,side=c.side,base=CFrame.new(proxy.pivot):ToObjectSpace(part.CFrame)})
  end
 end
 if proxy.iced then for _,e in ipairs(proxy.parts) do e.part.Material=Enum.Material.Ice end end
 proxy.shade=-1
end
function V:buildProxy(piece: any,owned: boolean,chunk: {number},code: string?): any?
 local cube=self.cube;local o=self.origin
 local fx=self:roleFx(code,chunk[1])
 local pfx=fx.proxy
 local ids={}
 for _,id in ipairs(chunk) do
  if not cube.removed[id] and not self.crackCells[id] and not self.sealedIds[id] and not (self.geodes[id] and not self.geodes[id].vein) then table.insert(ids,id) end
 end
 if #ids==0 then return nil end
 -- Halver: the final piece in two halves along the chunk's split plane.
 local plane=pfx.halves and piece.final and DigCube.split(cube,chunk) or nil
 local shapes={}
 local area,sx,sz,top,bottom=0,0,0,-math.huge,math.huge
 local function add(poly: {{number}},c: any,side: number?)
  local a,mx,mz=middle(poly)
  if a<=.02 then return end
  area+=a;sx+=mx*a;sz+=mz*a;top=math.max(top,c.y1);bottom=math.min(bottom,c.y0)
  table.insert(shapes,{poly=poly,grown=DigCube.grown(poly,code=='S' and SHOVEL_GROW or PROXY_GROW),y0=c.y0,y1=c.y1,side=side,stone=self:colorAt(c.y1-.01,mx,mz)})
 end
 for _,c in ipairs(piece.shell or piece.parts) do
  if plane then
   for side=-1,1,2 do
    local half=cutPoly(c.poly,plane.cx,plane.cz,-side*plane.nx,-side*plane.nz)
    if #half>=3 then add(half,c,side) end
   end
  else add(c.poly,c,nil) end
 end
 if area<=0 then return nil end
 local model=Instance.new('Model');model.Name='DigCrackPiece'
 local pivot=o+Vector3.new(sx/area,top,sz/area)
 -- The carved-ahead hole is held shut for players until the break.
 local aux=Instance.new('Folder');aux.Name='DigCrackHold'
 for _,c in ipairs(shapes) do
  for _,w in ipairs(DigCube.polyWedges(c.grown,c.y0+.02,c.y1+.03)) do
   local hold=fxPart(aux,'DigCrackFloor',c.stone,'WedgePart')
   hold.Transparency=1;hold.CanCollide=true;hold.CanQuery=false;hold.CanTouch=false;hold.CollisionGroup='Default'
   hold.Size=Vector3.new(w.size[1],w.size[2],w.size[3])
   hold.CFrame=CFrame.fromMatrix(o+Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
    Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
  end
 end
 -- An invisible core at the pivot carries the lights and the outline's
 -- Adornee model while the mesh is still being made.
 local core=fxPart(model,'DigCrackCore',shapes[1].stone);core.Transparency=1;core.Size=Vector3.one*.05;core.CFrame=CFrame.new(pivot)
 model.Parent=self.fx
 -- The target outline and tint in the drone's color (TARGET_*): strong on
 -- your own crew's piece, fainter on others'. It pulses while being cut.
 local highlight
 if V.TARGET_HIGHLIGHT and (owned or (self.targetHighlights or 0)<TARGET_HIGHLIGHTS) then
  local key=owned and 'own' or 'other'
  local tint=V.primaryColor(code)
  highlight=Instance.new('Highlight');highlight.Name='DigTarget';highlight.DepthMode=Enum.HighlightDepthMode.Occluded
  highlight.FillColor=tint;highlight.FillTransparency=1
  highlight.OutlineColor=tint:Lerp(Color3.new(1,1,1),.25)
  highlight.OutlineTransparency=1;highlight.Enabled=false;highlight.Adornee=model;highlight.Parent=model
  self.targetHighlights=(self.targetHighlights or 0)+1
 end
 local proxy={parts={},ids=ids,pivot=pivot,step=0,shade=0,joltAt=-10,model=model,core=core,highlight=highlight,since=os.clock(),outline=highlight and highlight.OutlineColor,
  turn=self.random:NextNumber(.7,1)*(self.random:NextInteger(0,1)*2-1),tipAxis=self.random:NextNumber(0,math.pi*2),
  fx=pfx,code=code,tone=pfx.tone or BLACK,seed=self.random:NextNumber(1,100),scale=1,progress=0,within=0,owned=owned,
  primary=V.primaryColor(code),hit=Vector3.zero,pops=0,sig=SIG[code or 'L'],
  vibAxis=CFrame.Angles(0,self.random:NextNumber(0,math.pi*2),0).LookVector,
  normal=plane and Vector3.new(plane.nx,0,plane.nz) or nil,radius=math.sqrt(area/math.pi),thick=top-bottom,
  planeAt=plane and o+Vector3.new(plane.cx,top-.1,plane.cz) or nil}
 if pfx.ball then
  -- Bubbler: a glassy bubble grows inside the piece as it is worked.
  local ball=fxPart(aux,'DigBubble',V.primaryColor(code),'Part')
  ball.Shape=Enum.PartType.Ball;ball.Material=Enum.Material.Glass;ball.Transparency=.75;ball.Size=Vector3.one*.05
  ball.CFrame=CFrame.new(pivot-Vector3.yAxis*proxy.thick*.3)
  proxy.ball=ball;proxy.ballSize=0
 end
 if pfx.light then
  -- Starforge: the piece heats up and glows a little on the pit walls.
  local light=Instance.new('PointLight');light.Name='DigHeat';light.Shadows=false
  light.Color=Color3.fromRGB(255,140,60);light.Range=8;light.Brightness=0;light.Parent=core
  proxy.light=light
 end
 aux.Parent=self.fx;proxy.aux=aux
 for _,id in ipairs(ids) do self.crackCells[id]=proxy end
 -- The animated chunks (pivot-local shapes); wedges if there are none.
 local meshShapes={}
 for _,c in ipairs(shapes) do
  local poly={}
  for _,v in ipairs(c.grown) do table.insert(poly,{o.X+v[1]-pivot.X,o.Z+v[2]-pivot.Z}) end
  table.insert(meshShapes,{poly=poly,y0=o.Y+c.y0+.02-pivot.Y,y1=o.Y+c.y1+proxyTop(code)-pivot.Y,color=c.stone,side=c.side})
 end
 local random=function() return self.random:NextNumber() end
 local sig=proxy.sig
 local rec=RockChunks.build(meshShapes,DigCube.voronoiSplit,random,sig and sig.tileArea,sig and sig.maxTiles)
 if rec then
  proxy.mesh=rec;rec.model.Parent=model
  proxy.shade=-1
 else
  self:proxyWedges(proxy,shapes)
 end
 if sig and sig.build then sig.build(self,proxy) end
 return proxy
end
-- Where the piece sits at its current stage (plus the pop after a crack),
-- with the role's own motion: a slam or pulse jolting it down, trembles and
-- jitters, the Bubbler's rise, the Halver halves sliding apart, the
-- Gridcutter's step down and the Singularity's squeeze. After the pop it
-- strains (a growing 40 Hz jitter) until it breaks.
function V:poseProxy(proxy: any,now: number)
 local fx=proxy.fx or {}
 local s=proxy.step+1
 local t=(now-proxy.joltAt)/CRACK_JOLT
 local pop=t<1 and .32*math.sin(math.pi*math.clamp(t,0,1))*(1-t*.5) or 0
 local lift,turn,tip=CRACK_LIFT[s]+pop,CRACK_TURN[s]*proxy.turn,CRACK_TIP[s]
 local progress=math.clamp(proxy.progress or 0,0,1)
 if fx.flat then lift=s>1 and -.06 or 0;turn=0;tip=0 end
 -- A signature type moves its own chunks (SIG); the piece itself only
 -- rises if that type floats it (the Bubbler), never the shared crack pop.
 local sig=proxy.sig
 if sig then lift=sig.lift and sig.lift(progress) or 0;turn=0;tip=0 end
 if fx.lift then lift+=fx.lift[1]+(fx.lift[2]-fx.lift[1])*progress end
 -- The pickaxe's cell never rises; each blow knocks it down a touch (its
 -- top is SHOVEL_TOP over the ground, so it stays above the skin).
 if fx.still then
  lift=0;turn=0;tip=0
  local u=now-(proxy.punchAt or -10)
  if u>=0 and u<.1 then lift-=.05*math.sin(math.pi*u/.1) end
 end
 if fx.slam and proxy.slamAt then
  local u=now-proxy.slamAt
  -- A heavy stamp: driven well down, then a small rebound.
  if u>=0 and u<.16 then lift-=.34*math.sin(math.pi*u/.16)
  elseif u>=.16 and u<.34 then lift+=.07*math.sin(math.pi*(u-.16)/.18) end
 end
 if fx.pulse and proxy.pulseAt then
  local u=now-proxy.pulseAt
  if u>=0 and u<.12 then lift-=.1*math.sin(math.pi*u/.12) end
 end
 -- The mesh pops its own chunks, so the whole piece lifts a little less.
 if proxy.mesh and not sig then lift*=.55 end
 -- A target stands proud of the rock only while it is mined (TARGET_*).
 local rise=proxy.mined or 0
 lift+=TARGET_RAISE*(1-(1-rise)^3)
 local shake=Vector3.zero
 if not self:reduced() then
  -- Builds to the final break (FRANTIC_*), only while it is being mined.
  local fr=progress^FRANTIC_POW*(proxy.mined or 0)
  local amp=(FRANTIC_SHAKE[1]+(FRANTIC_SHAKE[2]-FRANTIC_SHAKE[1])*fr)*math.min(1,(proxy.mined or 0)*4)
  if fx.jitter then amp+=fx.jitter[1]+(fx.jitter[2]-fx.jitter[1])*progress end
  if fx.tremble then amp+=fx.tremble*math.clamp((progress-.7)/.3,0,1) end
  if amp>0 then
   local q=math.floor(now*(FRANTIC_HZ[1]+(FRANTIC_HZ[2]-FRANTIC_HZ[1])*fr))*.37
   -- (Never down: a dip took the piece's top through the ground skin.)
   shake=Vector3.new(math.noise(q,proxy.seed,.1),math.abs(math.noise(.3,q,proxy.seed))*.35,math.noise(proxy.seed,q,.7))*(2*amp)
  end
  if fx.vibrate then
   shake+=proxy.vibAxis*((fx.vibrate[1]+(fx.vibrate[2]-fx.vibrate[1])*progress)*math.sin(now*34*2*math.pi))
  end
 end
 local pose=CFrame.new(proxy.pivot+Vector3.yAxis*lift+shake)
  *CFrame.Angles(0,turn,0)
  *CFrame.Angles(math.cos(proxy.tipAxis)*tip,0,math.sin(proxy.tipAxis)*tip)
 local scale=proxy.scale or 1
 local slide=0
 if proxy.normal and s>1 and not sig then slide=.18*(1-(1-math.clamp(t,0,1))^2) end
 proxy.slideVec=slide>0 and proxy.normal*slide or nil
 proxy.core.CFrame=pose
 if proxy.mesh then
  RockChunks.setPose(proxy.mesh,pose)
 else
  for _,e in ipairs(proxy.parts) do
   local base=scale~=1 and (e.base.Rotation+e.base.Position*scale) or e.base
   if e.side and slide>0 then base=CFrame.new(proxy.normal*(e.side*slide))*base end
   e.part.CFrame=pose*base
  end
 end
 if proxy.ball then proxy.ball.CFrame=CFrame.new(pose.Position-Vector3.yAxis*proxy.thick*.3) end
end
function V:shadeProxy(proxy: any,shade: number)
 if math.abs(shade-proxy.shade)<.01 then return end
 proxy.shade=shade
 if proxy.mesh then RockChunks.shade(proxy.mesh,proxy.tone,shade,proxy.hit);return end
 for _,e in ipairs(proxy.parts) do e.part.Color=e.stone:Lerp(proxy.tone,shade) end
end
-- The rock doing things while it is worked (RockChunks), the role's way
-- (ROLE_FX proxy.mesh): beam roles send a pulsing ripple out from the beam's
-- point with a glowing crest; slams and pulses send one shock ring and pop
-- chunks out; darts pop the chunk they hit; charged shots and volleys make
-- the rock shiver and pop chunks as the charge builds; every crack pops a
-- few chunks loose. Your own pieces animate at 30 Hz, others' at 12 Hz.
-- The effects for a piece, by the role that cut it.
function V:roleFx(code: string?,_cell: number?): any
 return ROLE_FX[code or 'L'] or ROLE_FX.L
end
local MESH_DEFAULT={ripple={amp=.09,len=2.4,speed=4.5,glow=.5}}
-- The crack pop, each role's own way (RockChunks.burst): how many chunks, how
-- hard, pried up on an edge or lifted out, and its shock ring (speed < 0
-- runs inward). Plays all through the work, bigger at each crack.
local BURST={
 L={count=2,strength=1.1,mode='pry',ring=.2,speed=11},
 C={count=3,strength=1.3,mode='lift',ring=.32,speed=15,width=1.2,glow=.55},
 B={count=1,strength=1,mode='lift',ring=.14,speed=9},
 N={count=1,strength=.8,mode='pry',ring=.08,speed=10,width=.6},
 U={count=2,strength=.8,mode='lift',ring=.18,speed=6,width=1.3},
 H={count=2,strength=1.35,mode='pry',ring=.22,speed=13},
 G={count=2,strength=1,mode='pry',ring=.12,speed=16,width=.6},
 Y={count=2,strength=1.4,mode='pry',ring=.24,speed=-10},
 M={count=3,strength=1.3,mode='lift',ring=.26,speed=14,glow=.7},
 I={count=3,strength=1.5,mode='pry',ring=.18,speed=16,width=.6},
 V={count=2,strength=1.1,mode='pry',ring=.16,speed=22,width=.6,glow=.8},
 P={count=2,strength=1.4,mode='pry',ring=.26,speed=14},
 A={count=2,strength=1.5,mode='lift',ring=.3,speed=12},
 Z={count=2,strength=1,mode='pry',ring=.22,speed=20,width=.8,glow=.85},
 -- (Owner, Dec 6, after the eased pops: "the rocks being hand mined still
 -- have the issue of teleporting up. fix this". Nothing in the pickaxe's
 -- cell moves up any more: no chunk pries out on a blow or on the break
 -- (`none`), and the cell stands only a hair over the ground. A blow shows
 -- as the cell driven down a touch, its flash, chips and dirt.)
 S={none=true},
}
V.BURST=BURST
-- Every drone type breaks the rock its own way (owner, Nov 22: "all drones
-- do the same progression of damage, and look the exact same"). Before,
-- every type darkened its piece, popped it loose at 85% and broke it out
-- in terrace stages; only small parameters differed. Now each type has one
-- process that reads from the play camera, driven by its chunk's progress.
-- These types work their whole chunk as one piece (DigCube.STYLES pieces
-- 'none') and the server cuts the cells as soon as the drone is on station
-- (STYLES early), so whatever sinks, leans or flies away shows the hole:
--  C Charger     stamp    each slam drives the rock down into a bowl; the rim tips out
--  N Needler     chip     each dart knocks one small bit clean out of the rock
--  B Ballcaster  swell    the cell swells and shivers, darkening, until the ball pops it
--  U Bubbler     float    the rock lifts out of its bed and drifts apart inside a bubble
--  H Halver      halve    a seam glows across it and the two halves lean apart
--  G Crescent    shear    each slash cuts a line across it; one side slides off along the cut
--  Y Singularity implode  the rock spirals in toward the middle and sinks
--  M Starfall    strike   untouched until the star lands; then thrown up and out
--  I Frostbite   freeze   ice spreads from the beam, then the frozen rock shivers
--  V Stormcaller scorch   each strike chars and jolts the rock around its bite
--  Z Lancer      drill    every pulse punches the hole under the lance deeper
-- The Striker keeps the classic terrace cut (pits stepping down, ripple,
-- crack pops); Ramiel and Nomad keep their charge pops.
do
 local ICE=Color3.fromRGB(214,240,255)
 local MOLTEN=Color3.fromRGB(255,122,36)
 local WHITEHOT=Color3.fromRGB(255,228,160)
 local function ease(t: number): number t=math.clamp(t,0,1);return t*t*(3-2*t) end
 local function dist(tile: any,h: Vector3): number return math.sqrt((tile.cx-h.X)^2+(tile.cz-h.Z)^2) end
 -- The chunks nearest the hit first, fixed once so the process is steady.
 local function order(proxy: any,rec: any): {any}
  if proxy.order then return proxy.order end
  local h=proxy.hit or Vector3.zero
  local key={}
  local list=table.clone(rec.tiles)
  for _,t in ipairs(list) do key[t]=dist(t,h)+math.random()*.7 end
  table.sort(list,function(a,b) return key[a]<key[b] end)
  proxy.order=list
  return list
 end
 local function neon(parent: Instance,name: string,color: Color3): BasePart
  local p=fxPart(parent,name,color);p.Material=Enum.Material.Neon;p.Transparency=1
  return p
 end
 SIG.C={ring={amp=.4,speed=16,width=1.5,glow=.35},tiles=function(self,proxy,rec,p)
  local R=math.max(rec.radius,1)
  local depth=math.min(1.8,proxy.thick*.45)*p
  local tilt=math.rad(28)*p
  return function(tile)
   local r=math.sqrt(tile.cx*tile.cx+tile.cz*tile.cz)
   local k=math.clamp(r/R,0,1)
   local ux,uz=1,0
   if r>1e-3 then ux,uz=tile.cx/r,tile.cz/r end
   return Vector3.new(0,-depth*(1-.7*k),0),CFrame.fromAxisAngle(Vector3.new(-uz,0,ux),tilt*k)
  end
 end}
 SIG.N={tileArea=1.3,maxTiles=12,tiles=function(self,proxy,rec,p,now)
  local list=order(proxy,rec)
  local gone=math.floor(p*#list*.92+.001)
  proxy.goneAt=proxy.goneAt or {}
  for i=1,math.min(gone,#list) do if not proxy.goneAt[list[i]] then proxy.goneAt[list[i]]=now end end
  return function(tile)
   local at=proxy.goneAt[tile]
   if not at then return nil end
   local u=(now-at)/.22
   if u>=1 then return nil,nil,nil,true end
   -- Knocked out: up and away from the middle, tumbling.
   local r=math.max(.3,math.sqrt(tile.cx*tile.cx+tile.cz*tile.cz))
   return Vector3.new(tile.cx/r*1.3*u,1.5*u-1.1*u*u,tile.cz/r*1.3*u),CFrame.Angles(2.4*u,0,1.5*u)
  end
 end}
 SIG.B={tiles=function(self,proxy,rec,p)
  local e=p*p
  return function(tile) return Vector3.new(tile.cx*.16*e,.55*e,tile.cz*.16*e) end
 end}
 SIG.U={lift=function(p: number): number return 1.8*ease(p) end,tiles=function(self,proxy,rec,p,now)
  local e=ease(p)
  return function(tile,i)
   return Vector3.new(tile.cx*.22*e,math.sin(now*2.4+i*1.7)*.16*e,tile.cz*.22*e),CFrame.Angles(.14*e*math.sin(i),0,.14*e*math.cos(i))
  end
 end}
 SIG.H={build=function(self,proxy)
  proxy.seam=neon(proxy.model,'HalverSeam',proxy.primary:Lerp(Color3.new(1,1,1),.35))
 end,tiles=function(self,proxy,rec,p)
  local n=proxy.normal
  if not n then return nil end
  local e=ease(p)
  local d=Vector3.yAxis:Cross(n)
  return function(tile)
   if not tile.side then return nil end
   return n*(tile.side*.85*e)-Vector3.yAxis*(.2*e),CFrame.fromAxisAngle(d,tile.side*math.rad(17)*e)
  end
 end,extra=function(self,proxy,rec,p)
  local seam=proxy.seam
  if not seam or not proxy.normal or not proxy.planeAt then return end
  local len=2.1*math.max(rec.radius,1)*ease(math.min(1,p*1.4))
  seam.Transparency=len>.05 and .15 or 1
  seam.Size=Vector3.new(.16,.08,math.max(.05,len))
  -- Size Z runs along the seam (the frame's Z axis is normal x up).
  seam.CFrame=CFrame.fromMatrix(proxy.planeAt,proxy.normal,Vector3.yAxis)
 end}
 -- Crescent: each slash leaves a cut line across the piece (along the
 -- slash); the rock on one side of it slides off along the cut and sinks a
 -- little, and the cut glows pale pink for a moment. Cuts add up.
 SIG.G={tiles=function(self,proxy,rec,p,now)
  proxy.cuts=proxy.cuts or {}
  local n=proxy.hits or 0
  local R=math.max(rec.radius,1)
  while #proxy.cuts<n do
   local k=#proxy.cuts+1
   local d=proxy.cutDirs and proxy.cutDirs[k] or Vector3.new(math.cos(k*2.1),0,math.sin(k*2.1))
   d=Vector3.new(d.X,0,d.Z);d=d.Magnitude>1e-3 and d.Unit or Vector3.xAxis
   table.insert(proxy.cuts,{d=d,n=Vector3.new(-d.Z,0,d.X),off=(math.random()-.5)*R*.7,at=proxy.hitAt or now,side=k%2==0 and 1 or -1})
  end
  return function(tile)
   local off,col=Vector3.zero,nil
   for _,c in ipairs(proxy.cuts) do
    local s=tile.cx*c.n.X+tile.cz*c.n.Z-c.off
    -- three stop-motion steps to slide, then it rests
    local u=math.clamp((now-c.at)/.16,0,1);u=1-(1-u)^3
    if s*c.side>0 then off+=c.d*(.38*u*c.side)+Vector3.new(0,-.14*u,0)+c.n*(.06*u*c.side) end
    local glow=1-math.clamp((now-c.at)/.45,0,1)
    if glow>0 and math.abs(s)<.5 then col=(col or tile.stone):Lerp(Color3.fromRGB(255,216,240),.55*glow) end
   end
   if off.Magnitude<1e-3 and not col then return nil end
   return off,nil,col
  end
 end}
 SIG.Y={tiles=function(self,proxy,rec,p)
  local e=ease(p)
  local spin=1.4*e
  local pull=.62*e
  local R=math.max(rec.radius,1)
  local c,s=math.cos(spin),math.sin(spin)
  return function(tile)
   local x,z=tile.cx,tile.cz
   local nx,nz=(x*c-z*s)*(1-pull),(x*s+z*c)*(1-pull)
   local r=math.sqrt(x*x+z*z)/R
   return Vector3.new(nx-x,-.9*e*(1-.5*r),nz-z),CFrame.Angles(0,-spin,0)
  end
 end}
 -- Starfall: nothing reacts before the star lands (owner: a rock reacts
 -- only once something touches it); the impact does the rest.
 SIG.M={tiles=function(self,proxy,rec,p,now)
  if p<1 then proxy.landAt=nil;return nil end
  -- landed: the strike heaves the rock up and out in two quick steps
  proxy.landAt=proxy.landAt or now
  local u=math.clamp((now-proxy.landAt)/.22,0,1);u=1-(1-u)^3
  return function(tile)
   return Vector3.new(tile.cx*.22*u,.55*u,tile.cz*.22*u),nil,tile.stone:Lerp(Color3.fromRGB(40,50,110),.3*u)
  end
 end}
 SIG.I={tiles=function(self,proxy,rec,p,now)
  local h=proxy.hit or Vector3.zero
  local front=(rec.radius+.8)*math.min(1,p*1.25)
  local shiver=math.clamp((p-.75)/.25,0,1)
  local frame=math.floor(now*8)
  return function(tile,i)
   if dist(tile,h)>front then return nil end
   local off=nil
   if shiver>0 then
    local q=frame*1.7+i*2.3
    off=Vector3.new(math.noise(q,i,.1),math.noise(i,q,.4)*.5,math.noise(q,.5,i))*(.12*shiver)
   end
   return off,nil,tile.stone:Lerp(ICE,.62),nil,Enum.Material.Ice
  end
 end}
 -- Stormcaller: each strike scorches the rock around its bite (wider with
 -- every strike) and jolts it, flickering violet, for a moment.
 SIG.V={ring={amp=.2,speed=22,width=.6,glow=.5},tiles=function(self,proxy,rec,p,now)
  local h=proxy.hit or Vector3.zero
  local n=proxy.hits or 0
  local reach=1.1+.5*n
  local jolt=math.clamp(1-(now-(proxy.hitAt or -9))/.3,0,1)
  local frame=now*9
  return function(tile,i)
   local k=math.clamp(1-dist(tile,h)/reach,0,1)
   if k<=0 then return nil end
   local off=nil
   if jolt>0 then
    local q=frame*1.3+i*2.1
    off=Vector3.new(math.noise(q,i,.1),math.noise(i,q,.3)*.8,math.noise(.2,q,i))*(.18*jolt*k)
   end
   local col=tile.stone:Lerp(Color3.fromRGB(64,46,104),.4*k)
   if jolt>0 then col=col:Lerp(Color3.fromRGB(222,176,255),.5*jolt*k) end
   return off,nil,col
  end
 end}
 -- Ramiel: the prism beam chars the cluster from the hit outward while it
 -- charges; at the end the blackened rock rises, held, before the blast.
 SIG.P={tiles=function(self,proxy,rec,p)
  local h=proxy.hit or Vector3.zero
  local front=(rec.radius+1)*math.min(1,p*1.3)
  local rise=math.clamp((p-.7)/.3,0,1)
  return function(tile,i)
   local burnt=math.clamp((front-dist(tile,h))/1.5,0,1)
   if burnt<=0 then return nil end
   return Vector3.new(0,.55*rise*rise+.04*math.sin(i*2.1)*rise,0),nil,tile.stone:Lerp(Color3.fromRGB(44,28,32),.5*burnt)
  end
 end}
 SIG.Z={ring={amp=.3,speed=20,width=.8,glow=.5},tiles=function(self,proxy,rec,p,now)
  local h=proxy.hit or Vector3.zero
  local n=proxy.hits or 0
  local reach=(.9+.45*n)*DigCube.CELL_SCALE/1.4 -- (wider with the Nov 23 cells)
  local deep=math.min(2.4,.45*n)
  local flash=math.clamp(1-(now-(proxy.hitAt or -9))/.16,0,1)
  return function(tile)
   local k=math.clamp(1-dist(tile,h)/reach,0,1)
   if k<=0 then return nil end
   return Vector3.new(0,-deep*k,0),nil,flash>0 and tile.color:Lerp(proxy.primary,.5*flash*k) or nil
  end
 end}
end
V.SIG=SIG
-- A signature type's piece: its hits ring the rock, its process runs on
-- the stop-motion grid with the rest of the chunk work.
function V:stepSignature(proxy: any,rec: any,now: number,cutting: boolean?)
 local def=proxy.sig
 local reduced=self:reduced()
 local function hit()
  proxy.hits=(proxy.hits or 0)+1;proxy.hitAt=now
  local r=def.ring
  if r and not reduced then RockChunks.ring(rec,now,proxy.hit,r.amp,r.speed,r.width,r.glow) end
 end
 if proxy.slamAt and proxy.slamAt~=proxy.meshSlam then proxy.meshSlam=proxy.slamAt;hit() end
 if proxy.pulseAt and proxy.pulseAt~=proxy.meshPulse then proxy.meshPulse=proxy.pulseAt;hit() end
 if def.every and cutting and not reduced and now-(proxy.ringAt or -9)>=def.every then
  proxy.ringAt=now
  local r=def.ring
  RockChunks.ring(rec,now,proxy.hit,r.amp,r.speed,r.width,r.glow)
 end
 if now-(proxy.meshAt or -1)<(proxy.owned and 1/31 or 1/12) then return end
 proxy.meshAt=now
 local p=math.clamp(proxy.progress or 0,0,1)
 local fn=def.tiles(self,proxy,rec,p,now)
 if fn and reduced then
  -- Reduced Motion: the colors and the result, less of the motion.
  local inner=fn
  fn=function(tile,i,t)
   local off,turn,col,hide,mat=inner(tile,i,t)
   return off and off*.4 or nil,nil,col,hide,mat
  end
 end
 if def.extra then def.extra(self,proxy,rec,p) end
 local tremble=(proxy.code=='B' and not reduced) and .015+.08*p*p or nil
 RockChunks.step(rec,now,{glowColor=proxy.primary:Lerp(Color3.new(1,1,1),.25),sig=fn,tremble=tremble})
end
function V:stepMesh(proxy: any,now: number,cutting: boolean?)
 local rec=proxy.mesh
 if not rec or proxy.dead then return end
 if proxy.sig then self:stepSignature(proxy,rec,now,cutting);return end
 local reduced=self:reduced()
 local m=proxy.fx.mesh or MESH_DEFAULT
 local progress=math.clamp(proxy.progress or 0,0,1)
 local kernel=DigCube.style(proxy.code).kernel
 local random=self.random
 local burst=BURST[proxy.code or 'L'] or BURST.L
 local small=reduced and .5 or 1
 -- Hits: a slam, a pulse, a dart (a jump in the work): the crack pop.
 if proxy.slamAt and proxy.slamAt~=proxy.meshSlam then
  proxy.meshSlam=proxy.slamAt
  RockChunks.burst(rec,now,proxy.hit,burst,random,1.3*small)
 end
 if proxy.pulseAt and proxy.pulseAt~=proxy.meshPulse then
  proxy.meshPulse=proxy.pulseAt
  RockChunks.burst(rec,now,proxy.hit,burst,random,small)
 end
 local last=proxy.meshProgress or progress
 proxy.meshProgress=progress
 if m.hits and progress-last>=.02 then
  local a=random:NextNumber(0,math.pi*2);local r=random:NextNumber(0,proxy.radius*.8)
  RockChunks.burst(rec,now,proxy.hit,burst,random,small,Vector3.new(math.cos(a)*r,0,math.sin(a)*r))
 end
 if m.charge then
  -- Chunks work loose as the charge builds: none before m.charge, about
  -- half the tiles by the end, each a small crack pop.
  local want=math.floor(math.clamp((progress-m.charge)/(1-m.charge),0,1)*#rec.tiles*.5)
  if want>proxy.pops then
   proxy.pops+=1
   RockChunks.burst(rec,now,proxy.hit,burst,random,(.6+.6*progress)*small)
  end
 end
 -- Beam roles: small crack pops all through each piece's work (at each
 -- third of the way to its crack), then the big one at the crack (crackHit).
 if kernel=='beam' and cutting then
  local mark=(proxy.step or 0)==0 and math.floor(math.clamp(proxy.within or 0,0,.999)*3) or 3
  local key=(proxy.piece or 0)*10+mark
  if mark>0 and mark<3 and key~=proxy.burstMark then
   proxy.burstMark=key
   RockChunks.burst(rec,now,proxy.hit,burst,random,.7*small)
  end
 end
 -- Throttle the vertex work: your own at 30 Hz, others' at 12 Hz.
 if now-(proxy.meshAt or -1)<(proxy.owned and 1/31 or 1/12) then return end
 proxy.meshAt=now
 local state={glowColor=proxy.primary:Lerp(Color3.new(1,1,1),.25),slide=proxy.slideVec,scale=proxy.scale}
 if m.ripple and kernel=='beam' and cutting and not reduced then
  local r=m.ripple
  local beat=.7+.3*math.sin(now*math.pi*2*(r.beat or 2.2))
  state.ripple={amp=1.8*r.amp*(.55+.45*progress)*beat,len=r.len,speed=r.speed,square=r.square,glow=r.glow,center=proxy.hit}
 end
 -- (not the pickaxe's cell: its chunks only ease loose, Dec 6)
 if cutting and not reduced and proxy.code~='S' then
  local fr=progress^FRANTIC_POW*(proxy.mined or 1)
  if fr>.01 then state.frantic={amp=FRANTIC_AMP*fr,fps=FRANTIC_FPS[1]+(FRANTIC_FPS[2]-FRANTIC_FPS[1])*fr,center=proxy.hit} end
 end
 if m.bulge then state.bulge=m.bulge*progress end
 if m.tremble and not reduced then state.tremble=m.tremble*progress*progress end
 RockChunks.step(rec,now,state)
end
-- Called every frame per cutting drone with its chunk's progress. `key` is
-- the chunk's ids string, `code` the role's style code (its pieces mode and
-- ROLE_FX treatment). A terrace stage that already broke (cutStage) never
-- shows again, even while the progress catches up.
function V:crackStage(key: string,progress: number,now: number,tint: Color3,owned: boolean,cutting: boolean?,code: string?,source: Instance?)
 local job=self.cracks[key]
 if job and job.code~=code then
  if job.proxy then self:dropProxy(job.proxy) end
  job=nil
 end
 if not job then
  job={ids=DigCube.parseKey(key),code=code}
  job.pieces=DigCube.pieces(self.cube,job.ids,DigCube.style(code).pieces)
  self.cracks[key]=job
  -- A chunk already part-cut when first seen starts at its stage, without the hit.
  job.stage=self:crackIndex(job,math.min(progress,.9999))
 end
 job.seen=now
 -- Full progress keeps the last piece up (popped, straining) until its break op.
 local index,within=self:crackIndex(job,math.min(progress,.9999))
 local k=math.floor(index/CRACK_STEPS)+1
 local step=index%CRACK_STEPS
 local cut=self.cutStage[key] or 0
 if k<=cut then k=cut+1;step=0;within=0;index=(k-1)*CRACK_STEPS end
 -- A piece stays up (popped, straining) until its own break op: the server
 -- carves it ahead, so the next piece must not show before that op lands.
 if k>cut+1 then k=cut+1;step=CRACK_STEPS-1;within=1;index=(k-1)*CRACK_STEPS+step end
 local piece=job.pieces[k]
 if not piece then return end
 if job.proxy and (job.proxy.dead or job.piece~=k) then
  if not job.proxy.dead then self:dropProxy(job.proxy) end
  job.proxy=nil
 end
 if not job.proxy then
  job.proxy=self:buildProxy(piece,owned,job.ids,code);job.piece=k
  if job.proxy then
   job.proxy.step=step;self:poseProxy(job.proxy,now)
   -- The stage before this one just broke: the whole piece jumps and twists.
   if k>1 and job.proxy.mesh and not self:reduced() then RockChunks.hop(job.proxy.mesh,now,self.random,1) end
  end
 end
 local proxy=job.proxy
 if not proxy then return end
 local fx=proxy.fx
 progress=math.clamp(progress,0,1)
 proxy.progress=progress;proxy.within=within
 local point=source and source:GetAttribute('DigPoint')
 if typeof(point)=='Vector3' then proxy.hit=Vector3.new(point.X-proxy.pivot.X,0,point.Z-proxy.pivot.Z) end
 proxy.slamAt=job.slamAt;proxy.pulseAt=job.pulseAt
 -- Mined amount (0 flush, 1 raised and outlined), eased toward whether a
 -- drone is cutting it right now.
 do
  local dt=math.clamp(now-(proxy.minedAt or now),0,.1);proxy.minedAt=now
  local goal=cutting and 1 or 0
  local m=proxy.mined or 0
  proxy.mined=goal>m and math.min(goal,m+dt/TARGET_RISE) or math.max(goal,m-dt/TARGET_RISE)
 end
 if proxy.highlight then
  -- Pulses gently while the drone works on it (owner, Nov 22); gone while
  -- it only charges or travels.
  local key=proxy.owned and 'own' or 'other'
  local m=proxy.mined
  proxy.highlight.Enabled=m>.02
  if cutting then proxy.pulseStart=proxy.pulseStart or now else proxy.pulseStart=nil end
  local wave=proxy.pulseStart and .5+.5*math.cos((now-proxy.pulseStart)*7) or 0
  local line=TARGET_LINE[key]*(1-.35*wave)
  proxy.highlight.OutlineTransparency=1-(1-line)*m
  proxy.highlight.FillTransparency=1-(1-TARGET_FILL[key])*m
  proxy.highlight.OutlineColor=proxy.outline:Lerp(Color3.new(1,1,1),.3*wave)
 end
 -- Darker as the drone works, back to full color at each crack (or the
 -- role's own tone and curve: over a charge, or only at its end).
 local amount
 if fx.src=='progress' then amount=progress
 elseif fx.src=='late' then amount=math.clamp((progress-.7)/.3,0,1)
 else amount=math.clamp(within,0,1)^(fx.pow or .88) end
 -- Owner, Nov 22: "some blackening is still needed. its impossible to see
 -- what you are mining". The piece being cut jumps to a clear share of its
 -- darkening the moment cutting starts (MINING_MARK, or the role's own
 -- start), then deepens with the work, so the target reads at a glance.
 if cutting then local start=fx.start or MINING_MARK;amount=start+(1-start)*amount end
 self:shadeProxy(proxy,(fx.cap or CRACK_SHADE)*amount)
 if proxy.light then proxy.light.Brightness=proxy.sig and 2.2*progress or .9*math.clamp(within,0,1)^1.5 end
 if fx.ice and progress>=fx.ice and not proxy.iced then
  proxy.iced=true
  for _,e in ipairs(proxy.parts) do e.part.Material=Enum.Material.Ice end
  if proxy.mesh then RockChunks.setMaterial(proxy.mesh,Enum.Material.Ice) end
 end
 if fx.compress then
  local scale=1-fx.compress*progress
  if math.abs(scale-proxy.scale)>.01 then
   proxy.scale=scale
   for _,e in ipairs(proxy.parts) do e.part.Size=e.size*scale end
  end
 end
 if proxy.ball then
  local size=2.3*proxy.radius*progress
  if math.abs(size-proxy.ballSize)>.02 then proxy.ballSize=size;proxy.ball.Size=Vector3.one*math.max(.05,size) end
 end
 if index>job.stage then
  job.stage=index
  if step>0 and step~=proxy.step then
   proxy.step=step;proxy.joltAt=now
   self:crackHit(proxy,step,k,{tint=tint,owned=owned})
  end
 end
 self:poseProxy(proxy,now)
 self:stepMesh(proxy,now,cutting)
end
function V:crackHit(proxy: any,step: number,k: number,hit: any)
 local point=proxy.pivot+Vector3.yAxis*(CRACK_LIFT[step+1]+.1)
 local volume=hit.owned and 1 or .55
 if proxy.sig then
  -- A signature type's process is its own feedback; the crack is heard.
  if self.ctx.audio then self.ctx.audio:play('crystal_impact',point,{pitch=.8+self.random:NextNumber(-.03,.03),level=volume*.4}) end
  return
 end
 if proxy.mesh then
  local now=os.clock()
  local burst=BURST[proxy.code or 'L'] or BURST.L
  RockChunks.burst(proxy.mesh,now,proxy.hit,burst,self.random,(self:reduced() and .5 or 1)*(1.2+.3*k))
  if not self:reduced() and proxy.code~='S' then RockChunks.hop(proxy.mesh,now,self.random,.7) end
 end
 local ctx=self.ctx
 -- Rock bits off every hit (the shovel throws its own from the blade).
 if proxy.code~='S' and not self:reduced() then
  local o=self.origin
  V.rockBits(point,self:colorAt(math.clamp(point.Y-o.Y-.2,0,self.cube.height-.01),point.X-o.X,point.Z-o.Z),hit.owned and 3+step or 2,hit.owned and 1 or .8,nil,self.random)
 end
 if proxy.code=='S' then
  -- A shovel scoop: no crystal crack, just gravel (the spade's thunk is CrewView's).
  if ctx.audio then ctx.audio:play('gravel_clink',point,{pitch=.85+.05*step+self.random:NextNumber(-.04,.04),level=volume*.7}) end
 else
  if ctx.crack then ctx.crack:playCrack(point) end
  if ctx.audio then
   ctx.audio:play('crystal_impact',point,{pitch=.72+.09*step+.04*k+self.random:NextNumber(-.03,.03),level=volume*(.32+.14*step)})
  end
 end
 -- A crack is a small beat: the piece pops loose (the motion is the effect),
 -- a crack sound, a couple of chips. No ring or dust; those belong to breaks.
 if self:reduced() or not hit.owned then return end
 local serverNow=workspace:GetServerTimeNow()
 local rock=self.holder and self.holder:FindFirstChild('Rock')
 local surface=rock and rock:FindFirstChildWhichIsA('BasePart')
 if ctx.impact and surface then ctx.impact:chips(serverNow,point,Vector3.yAxis,surface,1+step,point.Y-4) end
 -- (No camera beat for a shovel scoop: every few tenths of a second it shook.)
 if ctx.beat and proxy.code~='S' then ctx.beat('Crack',point,serverNow,.7+.3*step) end
end
-- A piece nobody is cutting any more goes quickly (its break op normally
-- clears it first): no outline hangs on after the rock has gone.
function V:stepCracks(now: number)
 for key,job in pairs(self.cracks) do
  if now-(job.seen or now)>.3 then
   self.cracks[key]=nil
   if job.proxy then self:dropProxy(job.proxy) end
  elseif job.proxy and not job.proxy.dead and now-job.proxy.joltAt<CRACK_JOLT then
   self:poseProxy(job.proxy,now)
  end
 end
end
function V:split(op: any,now: number)
 local cube=self.cube;local o=self.origin
 local parts=self:opParts(op)
 if #parts==0 then return end
 local area,cx,cz,volume,top,bottom=0,0,0,0,-math.huge,math.huge
 for _,q in ipairs(parts) do
  local a,mx,mz=middle(q.poly)
  area+=a;cx+=mx*a;cz+=mz*a;volume+=a*(q.y1-q.y0)
  top=math.max(top,q.y1);bottom=math.min(bottom,q.y0)
 end
 if area<=0 then return end
 cx/=area;cz/=area
 local bulk=math.max(volume,.5)^(1/3)
 local center=o+Vector3.new(cx,(top+bottom)*.5,cz)
 -- The role that broke it sets the colors, the rubble and the beat.
 local style=self:opStyle(op)
 local fx=self:roleFx(style.code,op.cells[1])
 local primary=V.primaryColor(style.code)
 local owned,accent=false,nil
 for _,id in ipairs(op.cells) do
  self:clearCrack(id)
  if self.mine[id] then owned=true end
  if op.geode then
   local player=Players.LocalPlayer
   owned=self.localOpened[id]==true or (self.geodeOwner[id]~=nil and player~=nil and self.geodeOwner[id]==player.UserId)
   -- Your own stays on screen through the freeze (it shakes); others go now.
   if not owned or self:reduced() then self:dropGeode(id) elseif self.geodes[id] then self.geodes[id].opening=true end
  end
  accent=accent or self.cellAccent[id]
  -- A nested stage leaves the chunk's cells (and who is cutting them) in
  -- place; so do the cells that sealed (their K beat still needs them).
  if not op.staged and not (op.except and op.except[id]) then
   self.mine[id]=nil;self.cellColor[id]=nil;self.cellCode[id]=nil;self.cellAccent[id]=nil
  end
 end
 accent=accent or primary
 -- Resonator chain links pop without a pause of their own. The server
 -- breaks them itself (neighbour cells, never in a DigOp), so one right
 -- after your own Resonator break counts as yours.
 local link=op.flag=='C' and style.code=='V'
 if link and not owned then owned=self:ownChainLink(op.cells[1],now)
 elseif style.code=='V' and owned and op.flag~='C' and not op.partial and not op.geode then self:markChain(op.cells,now) end
 -- Stormcaller: a chain link is struck by a small arc from the last break.
 if style.code=='V' then
  local at=o+Vector3.new(cx,top,cz)
  local last=self.stormAt
  if link and last and os.clock()-last.at<1.6 and (last.point-at).Magnitude<18 then
   self:boltShot(last.point+Vector3.yAxis*.4,at,owned,.45)
  end
  if not op.partial and not op.geode then self.stormAt={at=os.clock(),point=at} end
 end
 local strength=math.clamp(bulk*.36,.9,2.45)
 local heavy=owned and strength>=1.35
 local hold=0
 if owned and not self:reduced() and (op.tier>0 or now-(self.heldAt or -10)>=(op.partial and .9 or .3)) then
  -- A gem always gets the long pause; otherwise the role's hold class.
  local class=fx.hold
  if op.geode then
   -- Longer with each gem opened midair (owner, Nov 22: "more of the
   -- electricity and delay"): 4 frames for the first, +2 a step, up to 14.
   local next=os.clock()-(self.comboAt or -10)>DigCube.STREAK_WINDOW and 1 or (self.combo or 0)+1
   hold=math.min(14,HOLD_GEODE_FRAMES+2*(next-1))/60
  elseif op.tier>0 then hold=HOLD_GEM
  elseif not V.NORMAL_ROCK_FREEZE or link then hold=0
  elseif op.partial then hold=HOLD_PIECE
  elseif class=='piece' then hold=HOLD_PIECE
  elseif class=='split' then hold=HOLD_SPLIT
  elseif class=='heavy' then hold=HOLD_HEAVY
  else hold=heavy and HOLD_HEAVY or HOLD_SPLIT end
  if hold>0 then self.heldAt=now end
  -- A big rock formation breaking stops the whole game for a moment (the
  -- client hit-stop, light: a few frames, a small camera punch), like the
  -- field rocks' pause but only where the rock is big enough to earn it.
  if V.NORMAL_ROCK_FREEZE and self.ctx.freeze and not op.geode and not op.partial and not link and op.tier<=0
   and (bulk>=PAUSE_BULK or BIG_ATTACK[style.code] and bulk>=PAUSE_BULK-1.5) and os.clock()-(self.pausedAt or -10)>=.5 then
   local frames=math.clamp(math.floor(2+(bulk-PAUSE_BULK)*1.2+.5),2,5)+(BIG_ATTACK[style.code] and 1 or 0)
   local pause=frames/60
   self.pausedAt=os.clock()
   self.ctx.freeze(pause,{light=true,shake=.035,punch=1.5})
   hold=math.max(hold,pause);self.heldAt=now
   self.frozeFor=op
  end
  -- Any other hold of your own break is the client freeze too (owner, Nov
  -- 23: a pause must freeze everything, not just the rock): a light one.
  if hold>0 and self.frozeFor~=op and self.ctx.freeze and not op.geode then
   self.ctx.freeze(hold,{light=true,shake=.02,punch=.6})
   self.frozeFor=op
  end
 end
 -- Opening your sealed gem: the whole game freezes for the hold (the client
 -- hit-stop: world, drones, particles, you and the camera), then it breaks
 -- and bounces you straight up.
 local gem=op.tier>0 and rgb(DigCube.ORES[math.clamp(op.tier,1,#DigCube.ORES)].color) or nil
 -- A drone broke an ore vein open (or a treasure pocket): the crystals
 -- shake hard through the hold, then go with the break, and the reveal is
 -- the full gem blast (reveal: op.rich).
 if op.tier>0 and not op.geode and not op.partial then
  for _,id in ipairs(op.cells) do
   local g=self.geodes[id]
   if g and g.vein then
    op.rich=true;g.breaking=now
    table.insert(self.pending,{at=now+hold,run=function() self:dropGeode(id) end})
   end
   if cube.treasure and cube.treasure[id] then op.rich=true;op.treasure=true end
  end
 end
 local tense=op.geode and owned and hold>0
 local combo=tense and self:geodeCombo() or 1
 if tense then self.comboPower=comboPower(combo) end
 if tense then
  -- The freeze reads as tension, not lag: the sealed cell keeps shaking
  -- (hard at first, settling), its cracks blaze up, the rays flare, a deep
  -- crack sounds on the very first frame, and the camera punches in.
  local id=op.cells[1]
  -- The loudest crack cuts (the large rock pool), at full level, with the
  -- crystal crack and a heavy impact under them, on the very first frame.
  if self.ctx.audio then
   local power=self.comboPower or 1
   self.ctx.audio:play('crystal_split',center,{level=.6+.8*power,rockSize=9})
   self.ctx.audio:play('crystal_impact',center,{pitch=.8,level=.5+.65*power,rockSize=9})
  end
  if self.ctx.crack then self.ctx.crack:playCrack(center) end
  if self.ctx.freeze then
   self.ctx.freeze(hold,{tint=gem,onFrame=function(u) self:tenseGeode(id,u) end})
  end
 end
 if op.geode and owned then
  local at=center;local id=op.cells[1]
  -- Jumping from one sealed gem to the next without touching the ground
  -- is a combo: each crack after the pause rings a step higher (owner,
  -- Nov 22). stepGeodes resets it once you stand on solid ground.
  table.insert(self.pending,{at=now+hold,run=function()
   self:dropGeode(id);self:bounce(at,combo)
   local audio=self.ctx.audio
   local pitch=math.min(2.2,1+.12*(combo-1))
   if audio then
    audio:play('crystal_split',at,{pitch=pitch,level=1.5+.08*math.min(combo,6),rockSize=9})
    audio:play('crystal_release_tink',at,{pitch=pitch*1.05,level=1.1})
   end
  end})
 end
 local glow=owned and (gem~=nil or not op.partial)
 -- Gems override the role's color.
 local flashColor=gem and gem:Lerp(FLASH,.2) or primary:Lerp(FLASH,.3)
 if tense then
  -- Flash and rubble come with the break, after the freeze.
  table.insert(self.pending,{at=now+hold,run=function() self:flash(op,os.clock(),os.clock()+.04,flashColor,glow) end})
 else
  self:flash(op,now,now+hold+.04,flashColor,glow)
 end
 -- Loose physics rubble only for the final cut (owner, Nov 22); a nested
 -- stage is just its outline growing (the flash over its shell).
 -- Rubble flies out from where the hit was: the chunk's center (the
 -- drone's contact point), or the top of a volley's seed cell.
 if not op.partial then
  local from
  local seed=fx.rubble.seed and cube.cells[op.cells[1]]
  if seed then from=o+Vector3.new(seed.cx,seed.y1,seed.cz)
  else
   local bx,bz=DigCube.chunkCenter(cube,op.cells)
   from=o+Vector3.new(bx,center.Y,bz)
  end
  if tense then table.insert(self.pending,{at=now+hold,run=function() self:shards(op,os.clock(),from,fx.rubble) end})
  else self:shards(op,now+hold,from,fx.rubble) end
 end
 -- Spread over a big break (spreadPoints); its reach from the middle.
 local spots=op.partial and {} or self:spreadPoints(op)
 local extent=0
 for _,q in ipairs(parts) do for _,v in ipairs(q.poly) do extent=math.max(extent,math.sqrt((v[1]-cx)^2+(v[2]-cz)^2)) end end
 local info={center=center,point=o+Vector3.new(cx,top,cz),ground=o.Y+bottom,bulk=bulk,strength=strength,owned=owned,heavy=heavy,spots=spots,extent=extent,role=style.role,
  color=self:colorAt(top-.01,cx,cz),primary=primary,accent=accent,fx=fx,link=link}
 -- The break's particles take the drone type's look (a gem's stay its own).
 local function beat()
  if self.ctx.withRole and op.tier<=0 then self.ctx.withRole(style.role,function() self:burst(op,info) end)
  else self:burst(op,info) end
 end
 if hold>0 then table.insert(self.pending,{at=now+hold,run=beat})
 else beat() end
end
-- Your own Resonator break: its cells and their same-layer neighbours, the
-- only cells its chain links can be (up to three, .15 s apart), for a
-- moment. A link op landing in one of them is yours.
local CHAIN_WINDOW=.8
function V:markChain(cells: {number},now: number)
 self:ownChainLink(-1,now) -- drops the expired ones
 local set={}
 for _,id in ipairs(cells) do
  set[id]=true
  local c=self.cube.cells[id]
  if c then for _,n in ipairs(c.neighbors) do set[n]=true end end
 end
 table.insert(self.chains,{at=now,cells=set})
end
function V:ownChainLink(id: number,now: number): boolean
 local mine=false
 for i=#self.chains,1,-1 do
  local chain=self.chains[i]
  if now-chain.at>=CHAIN_WINDOW then table.remove(self.chains,i)
  elseif chain.cells[id] then mine=true end
 end
 return mine
end
-- A cell that sealed into a geode (K): the crack-seal beat. The piece stops,
-- a gem-colored flash over the cell, a crack and a couple of chips. No
-- rubble and no streaks; the sealed cell itself comes from syncGeodes.
function V:sealBeat(op: any,now: number)
 local ctx=self.ctx
 local owned=false
 local sealCode=op.code or self.cellCode[op.cells[1]]
 for _,id in ipairs(op.cells) do
  self:clearCrack(id)
  if self.mine[id] then owned=true end
  self.mine[id]=nil;self.cellColor[id]=nil;self.cellCode[id]=nil;self.cellAccent[id]=nil
 end
 local c=self.cube.cells[op.cells[1]]
 if not c then return end
 local gem=rgb(DigCube.ORES[math.clamp(op.tier,1,#DigCube.ORES)].color)
 local hold=0
 if owned and not self:reduced() and now-(self.heldAt or -10)>=.3 then hold=HOLD_PIECE;self.heldAt=now end
 self:flash(op,now,now+hold+.04,gem:Lerp(FLASH,.2),owned)
 local point=self.origin+Vector3.new(c.cx,c.y1+.1,c.cz)
 if ctx.crack then ctx.crack:playCrack(point) end
 if ctx.audio then ctx.audio:play('crystal_impact',point,{pitch=.8,level=.9*(owned and 1 or .62)}) end
 if self:reduced() then return end
 -- The crust over the ore cracks and flies off (ORE_*): a thin slab of the
 -- cell's top, split and thrown like any break, so the socket and the
 -- crystals coming up are clearly what it uncovered.
 if self:physicsReady() then
  local crust={{poly=DigCube.grown(c.poly,-.08),y0=c.y1-.05,y1=c.y1+.32,cell=op.cells[1]}}
  local code=sealCode
  local rf=self:roleFx(code,op.cells[1]).rubble or ROLE_FX.L.rubble
  self:shards({cells={op.cells[1]},parts=crust,tier=0,flag='',code=code},now+hold,point,rf)
 end
 local rock=self.holder and self.holder:FindFirstChild('Rock')
 local surface=rock and rock:FindFirstChildWhichIsA('BasePart')
 if ctx.impact and surface then ctx.impact:chips(workspace:GetServerTimeNow(),point,Vector3.yAxis,surface,2,point.Y-4) end
end
-- The break's sparks (primary to accent), from a box the size of each broken
-- cell, so they start exactly in the rock that broke. The spinning
-- rectangles are gone: the 3D streaks (burst) are the one lingering layer.
local CLOUD_CELLS=4 -- fewer, so a break reads as one beat, not a cloud
function V:breakCloud(op: any,e: any,big: boolean)
 if self:reduced() or (self.clouds or 0)>=8 then return end
 local o=self.origin
 local cells={}
 -- The round spark discs stay by the beam (owner, Nov 22): the cells
 -- nearest the chunk's middle, within a few studs.
 local hub=op.hub or Vector3.zero
 local near={}
 for _,q in ipairs(self:opParts(op)) do
  local _,mx,mz=middle(q.poly)
  local d=(mx-hub.X)^2+(mz-hub.Z)^2
  if not op.hub or d<=3.5*3.5 then table.insert(near,{q=q,d=d}) end
 end
 table.sort(near,function(a,b) return a.d<b.d end)
 for i,entry in ipairs(near) do
  if i>CLOUD_CELLS then break end
  local q=entry.q
  local minX,maxX,minZ,maxZ=math.huge,-math.huge,math.huge,-math.huge
  for _,v in ipairs(q.poly) do minX=math.min(minX,v[1]);maxX=math.max(maxX,v[1]);minZ=math.min(minZ,v[2]);maxZ=math.max(maxZ,v[2]) end
  local _,mx,mz=middle(q.poly)
  if maxX-minX>.2 and maxZ-minZ>.2 then
   table.insert(cells,{minX=minX,maxX=maxX,minZ=minZ,maxZ=maxZ,y0=q.y0,y1=q.y1,cx=mx,cz=mz})
  end
 end
 if #cells==0 then return end
 local holder=Instance.new('Folder');holder.Name='DigBreakCloud';holder.Parent=self.fx
 self.clouds=(self.clouds or 0)+1
 holder.Destroying:Connect(function() self.clouds-=1 end)
 local k=big and 1 or .65
 local bulk=math.clamp(e.bulk,1.5,5)
 local share=1/#cells
 local function count(n: number): number
  -- Spread across the cells, at least one each when there is any to give.
  local x=n*k*share
  return math.floor(x)+(self.random:NextNumber()<x%1 and 1 or 0)
 end
 for _,c in ipairs(cells) do
  local box=fxPart(holder,'Cell',e.primary);box.Transparency=1
  box.Size=Vector3.new(math.max(.4,(c.maxX-c.minX)*.8),math.max(.4,(c.y1-c.y0)*.8),math.max(.4,(c.maxZ-c.minZ)*.8))
  box.Position=o+Vector3.new(c.cx,(c.y0+c.y1)*.5,c.cz)
  -- Sparks in the role's colors: bright and quick; they carry the glow.
  local sparks=Instance.new('ParticleEmitter');sparks.Name='Sparks';sparks.Enabled=false;sparks.Rate=0
  sparks.Shape=Enum.ParticleEmitterShape.Box;sparks.ShapeStyle=Enum.ParticleEmitterShapeStyle.Volume
  sparks.LockedToPart=false;sparks.Parent=box
  EnergyDisc.configure(sparks,.5*k,.05,1,0,.35)
  sparks.LightEmission=.7;sparks.LightInfluence=0;sparks.Brightness=1.5
  sparks.Color=ColorSequence.new(e.primary:Lerp(BEAM_CORE,.35),e.accent)
  sparks.Lifetime=NumberRange.new(.4,.8);sparks.Speed=NumberRange.new(14,28);sparks.SpreadAngle=Vector2.new(70,70)
  sparks.EmissionDirection=Enum.NormalId.Top;sparks.Acceleration=Vector3.new(0,-30,0);sparks.Drag=1.5
  if self.ctx.styleParticle and e.role then pcall(self.ctx.styleParticle,sparks,e.role) end
  sparks:Emit(count(4+1.5*bulk))
 end
 task.delay(1.2,function() holder:Destroy() end)
end
-- Where a break's effects go (owner, Nov 22: a drone that breaks a TON of
-- cells needs its effects spread over all of them, not one cell's worth in
-- the middle): up to 6 points over the broken rock, about one per 12 square
-- studs, picked far apart (the biggest part first). Each {pos=top surface,
-- area=its share}. One point for an ordinary single-cell break.
function V:spreadPoints(op: any,most: number?): {any}
 local o=self.origin
 local parts={}
 local total=0
 for _,q in ipairs(self:opParts(op)) do
  local a,mx,mz=middle(q.poly)
  if a>.05 then table.insert(parts,{a=a,x=mx,z=mz,y=q.y1,poly=q.poly,y0=q.y0});total+=a end
 end
 if #parts==0 then return {} end
 local n=math.clamp(math.floor(total/12+.5),1,most or 6)
 table.sort(parts,function(a,b) return a.a>b.a end)
 local picked={parts[1]}
 while #picked<math.min(n,#parts) do
  local best,score=nil,-1
  for _,q in ipairs(parts) do
   local d=math.huge
   for _,p in ipairs(picked) do d=math.min(d,(q.x-p.x)^2+(q.z-p.z)^2) end
   if d>score then best,score=q,d end
  end
  if not best or score<=1e-6 then break end
  table.insert(picked,best)
 end
 local out={}
 for _,q in ipairs(picked) do table.insert(out,{pos=o+Vector3.new(q.x,q.y,q.z),area=total/#picked,part=q}) end
 return out
end
-- One clear beat per break, in the breaking role's way (ROLE_FX): its
-- sounds, its contact (a ring and particles; none for projectile roles,
-- whose ring and burst RoleEffectView draws, or the Lancer's pulse), a light,
-- the 3D streaks (at most five boxes) and the camera hit. Your own breaks
-- get the light, the contact and the second streak color; other players'
-- breaks play smaller and without them, so your own crew's work stands out.
function V:burst(op: any,e: any)
 local ctx=self.ctx
 local now=workspace:GetServerTimeNow()
 local point,ground,strength=e.point,e.ground,e.strength
 local volume=e.owned and 1 or .62
 local vivid=e.color:Lerp(Color3.fromRGB(255,246,226),.62)
 local primary=e.primary or vivid
 local fx=e.fx or ROLE_FX.L
 local lively=not self:reduced()
 local gem=op.tier>0
 if op.partial then
  -- A stage of a chunk breaks: a step toward the full split, kept small.
  if ctx.audio then
   ctx.audio:play('crystal_impact',point,{pitch=.88+.14*(op.stage or 1)+self.random:NextNumber(-.03,.03),level=volume*.9,rockSize=e.bulk})
   ctx.audio:play('crystal_release_tink',point,{level=volume*.5,pitch=1+.1*(op.stage or 1)})
  end
  if lively then
   V.rockBits(point,e.color,e.owned and 6 or 3,1,nil,self.random)
   if e.owned then
    self:lightFlash(e.center,primary,10+2*e.bulk,4,.3)
    if ctx.beat then ctx.beat('Hit',point,now,1) end
   end
  end
  return
 end
 -- Your shovel's break was already played on its last bite (Field:shovelBite).
 local guessed=V.SHOVEL_PREDICT
 local predicted=fx.code=='S' and e.owned and guessed~=nil and os.clock()-guessed.at<1.5 and (guessed.point-point).Magnitude<9
 if predicted then V.SHOVEL_PREDICT=nil end
 if lively and not predicted then
  V.rockBits(point,e.color,(e.owned and 9 or 4)+math.floor(math.min(e.bulk or 1,6)),e.owned and 1.15 or .9,nil,self.random)
 end
 if ctx.audio and not predicted then
  if fx.sounds=='classic' then
   ctx.audio:play('crystal_split',point,{level=volume,rockSize=e.bulk})
   ctx.audio:play('crystal_impact',point,{level=volume*math.clamp(strength,.9,1.25)})
   ctx.audio:play('crystal_release_tink',point,{level=volume})
  else
   for _,cue in ipairs(fx.sounds) do
    -- Sequence breaks climb (the Gridcutter zipper, Resonator chain links).
    ctx.audio:play(cue.cue,point,{pitch=(cue.pitch or 1)+(cue.seq or 0)*(op.seq or 0),level=volume*(cue.level or 1),rockSize=cue.rock or e.bulk})
   end
  end
 end
 -- A gem bursts out with the rock, not after it, and its color takes over.
 if gem then self:reveal({tier=op.tier,treasure=op.treasure,center=e.center+Vector3.yAxis*1.2,ground=ground,size=e.bulk,owned=e.owned,op=op},os.clock()) end
 if not lively then return end
 if not gem and fx.spray and not predicted then self:spray(e.point,fx.spray,e.owned) end
 if not gem and fx.quake then
  -- Weight, not heat: a wide shockwave and dust, no spark discs.
  self:shockwave(e.point,e.owned,true)
 elseif not gem and fx.contact then
  op.hub=e.point-self.origin
  self:breakCloud(op,{primary=primary,accent=e.accent or primary,bulk=e.bulk,role=e.role},e.owned)
 end
 -- The 3D streaks (owner: the old rectangles): in the rock's tone, plus two
 -- in the role's color for your own breaks; at most five, so only the
 -- streak boxes (no embers). A gem's reveal carries its own.
 if not gem and ctx.impact then
  local opts={life=1.3,lift=fx.lift or 1,speed=fx.speed or 1,cap=24}
  local spots=e.spots or {}
  if #spots>1 then
   -- A big break: streaks over every part of it, sized for each part.
   for i,spot in ipairs(spots) do
    local s=math.clamp(math.sqrt(spot.area)*.36,.8,1.8)
    ctx.impact:fireworks(spot.pos,ground,vivid,s*2.4,now,2,opts)
    if e.owned and i<=3 then ctx.impact:fireworks(spot.pos,ground,primary,s*2.4,now,1,opts) end
   end
  else
   ctx.impact:fireworks(point,ground,vivid,strength*2.4,now,3,opts)
   if e.owned then ctx.impact:fireworks(point,ground,primary,strength*2.4,now,2,opts) end
  end
 end
 -- The camera hit (and the climbing tink of a streak), shared with the
 -- field rocks; a chain link is a small one.
 local beat=e.link and strength*.6 or strength
 -- Big shakes are for big attacks (the slam, Ramiel, Nomad, the
 -- Singularity) and huge formations; everything else is a small hit.
 -- (A medium chunk is about 6 studs on a side, so bulk, not the field
 -- rocks' strength, decides: nearly every dig break used to shake heavy.)
 local big=not e.link and (BIG_ATTACK[fx.code or ''] or e.bulk>=BIG_BULK)
 -- (The pickaxe's break is a small beat, played on the blow when it was
 -- predicted: Field:shovelBite. Owner, Dec 3: "too much ... screenshake".)
 if fx.code=='S' then
  if ctx.beat and e.owned and not predicted then ctx.beat('Crack',point,now,1) end
 elseif ctx.splitBeat then ctx.splitBeat(point,beat,now,false,e.owned,nil,big)
 elseif ctx.beat then ctx.beat(e.heavy and 'HeavySplit' or 'Split',point,now,math.clamp(beat*.58,.6,1.35)*volume) end
 if not e.owned or gem then return end
 if fx.light then self:lightFlash(e.center,primary,14+3*e.bulk,7,.45) end
 local effects=ctx.effects
 local contact=fx.contact
 if not effects or not contact then return end
 local floor=Vector3.new(point.X,ground+.085,point.Z)
 -- The round things (contact particles, rings, specialist contacts) stay
 -- at the beam (owner, Nov 22); only the 3D streaks spread over a big break.
 if contact=='Striker' then
  effects.Pulse(floor,primary:Lerp(BEAM_CORE,.3),strength*.55,strength*6.6,.58)
  -- The field rocks' CrystalBreak burst is gone from dig breaks (owner,
  -- Nov 22: effects should show things, not be overused): its lingering
  -- drifting dust became big gold blobs over the dig, on top of the break's
  -- own sparks, ring and streaks, which still mark it.
 elseif contact=='Charger' then
  effects.Pulse(floor,primary,strength*.55,strength*8,.58,nil,1.6)
  -- (No Touchdown burst: the ring and the stamped crater say it.)
 elseif contact=='Resonator' and e.link then
  effects.Pulse(floor,primary,.3,3,.3)
 elseif effects.SpecialistContact then
  if contact=='Bubbler' then
   -- The rubble floats up, then the bubble pops.
   local at=point+Vector3.yAxis*1.2
   table.insert(self.pending,{at=os.clock()+.7,run=function()
    effects.SpecialistContact('Bubbler',at,Vector3.yAxis,false,MUTE,primary)
    if ctx.beat then ctx.beat('Pop',at,workspace:GetServerTimeNow(),1) end
   end})
  else
   effects.SpecialistContact(contact,point,Vector3.yAxis,false,MUTE,primary)
  end
  if contact=='Resonator' then
   -- Two rings, a beat apart, ringing out across the pit.
   local accent=e.accent or primary
   effects.Pulse(floor,accent,.4,10,.45)
   table.insert(self.pending,{at=os.clock()+.08,run=function() effects.Pulse(floor+Vector3.yAxis*.04,primary,.4,10,.45) end})
  end
 end
end

-- A gem: the one thing that should outshine everything else. Its color
-- takes over the break (flash, light, particles, rings), a light lingers on
-- the pit walls, and the camera hits twice. The dropped gem then carries its
-- own aura (PickupView).
function V:reveal(e: any,now: number)
 local ctx=self.ctx
 local color=rgb(DigCube.ORES[e.tier].color)
 local light=color:Lerp(Color3.new(1,1,1),.4)
 local serverNow=workspace:GetServerTimeNow()
 local weight=e.owned==false and .6 or 1
 if ctx.audio then ctx.audio:play('gem_reveal',e.center,{pitch=1+e.tier*.08,level=1}) end
 if not self:reduced() then
  local k=1+e.tier*.2
  self:lightFlash(e.center,color,(20+e.tier*3)*weight,10*weight,1.4)
  if ctx.effects then
   -- Gems get more than a plain break (owner, Nov 22): two waves of gem
   -- particles, discs in the gem's light color and two rings.
   ctx.effects.ImpactParticles(e.center,color,k*1.3,'GemReward')
   ctx.effects.ImpactParticles(e.center,light,k*1.1,'CrystalBreak',nil,color)
   ctx.effects.Pulse(Vector3.new(e.center.X,e.ground+.1,e.center.Z),color,.6,(4+e.tier*1.8)*weight,.55)
   task.delay(.1,function()
    ctx.effects.ImpactParticles(e.center+Vector3.yAxis*.6,light,k,'GemReward')
    ctx.effects.Pulse(e.center,light,.35,(2.5+e.tier)*weight,.35)
   end)
  end
  if ctx.impact then ctx.impact:fireworks(e.center,e.ground,light,(1.3+e.tier*.15)*2.2*weight,serverNow,e.owned==false and 6 or 12) end
  -- The rock's own break particles, in the gem's colors.
  if e.op then self:breakCloud(e.op,{primary=light,accent=color,bulk=math.max(3,e.size or 3)},e.owned~=false) end
  if e.op and (e.op.geode or e.op.rich) then self:geodeBlast(e.center,e.ground,color,light,e.tier,weight,serverNow) end
  -- An impact you feel: a heavy shake, then a second hit a beat later.
  if ctx.beat then
   ctx.beat('HeavySplit',e.center,serverNow,(1.5+e.tier*.2)*weight)
   task.delay(.12,function() ctx.beat('Split',e.center,workspace:GetServerTimeNow(),(1+e.tier*.12)*weight) end)
  end
 end
 if e.treasure and not self:reduced() and ctx.effects then
  -- Jackpot: a treasure pocket pays several rare gems (no on-screen text).
  for i=1,2 do task.delay(i*.14,function() ctx.effects.ImpactParticles(e.center+Vector3.yAxis*i*.6,rgb(DigCube.ORES[((e.tier+i-2)%#DigCube.ORES)+1].color),1.2,'GemReward') end) end
 end
 if e.treasure and ctx.audio then ctx.audio:play('gem_reveal',e.center,{pitch=1.5,level=1}) end
end

-- Sealed gem cells (owner, Nov 22). When a chunk holds a gem, the server
-- keeps that one cell until its owner jumps on it. It is drawn as an ore
-- crystal cluster (buildGeode, Nov 23), the crystals shivering a little
-- with anticipation (faster the longer it waits), tiny glowing motes
-- drifting up and short god-ray beams bursting out in every direction, so
-- there is clearly something good inside. Owner is replicated on
-- the holder ("id:tier:owner;..."); it is kept after the cell leaves the
-- list, because the opening op can arrive a moment later.
local GEODE_WAIT=.6 -- seconds a vanished geode keeps drawing until its op lands
local RAY_COUNT=9
local RAY_FADE=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(.35,.7),NumberSequenceKeypoint.new(1,1)})
function V:clearGeodes()
 for id in pairs(self.geodes) do self:dropGeode(id) end
 self.geodes={};self.geodeOwner={};self.localOpened={}
end
function V:dropGeode(id: number)
 local g=self.geodes[id]
 if not g then return end
 g.model:Destroy();self.geodes[id]=nil
end
function V:syncGeodes()
 if not self.holder or not self.cube then return end
 local list=self.holder:GetAttribute('Geodes')
 local seen={}
 if type(list)=='string' then
  for id,tier,owner,treasure in string.gmatch(list,'(%d+):(%d+):(%-?%d+):?(%d?)') do
   local n=tonumber(id) :: number
   seen[n]=true
   self.geodeOwner[n]=tonumber(owner)
   -- The sealed cell is no longer being worked: no outline or proxy on it.
   self:clearCrack(n)
   if not self.geodes[n] and not self.cube.removed[n] and self.cube.cells[n] and not self.localOpened[n] then
    self:buildGeode(n,tonumber(tier) or 1)
    self.geodes[n].tier=tonumber(tier) or 1;self.geodes[n].treasure=treasure=='1'
   end
  end
 end
 for id,g in pairs(self.geodes) do
  if not seen[id] and not g.leftAt and not g.vein then g.leftAt=os.clock() end
 end
end
-- Ore (owner, Nov 23: "ores should be completeley reworked in how they look,
-- and how they appear. currently they just, appear"). A sealed gem cell is a
-- cluster of the mineral's real faceted gems (GemAppearance, the same gem
-- you collect) standing out of a dark, cracked socket over a glowing root.
-- It appears in beats: the cell's crust cracks and flies off (sealBeat),
-- then the crystals push up out of the rock one by one with a small
-- overshoot, each with a puff and a rising chime (stepGeodes), and only then
-- the halo, motes and rays start. Jump on it to open it, as before.
local ORE_CRYSTALS={3,6} -- crystals in a cluster (more with tier; a treasure has the most)
local ORE_HEIGHT={1.5,3.4} -- studs, the tallest crystal (by cell size)
local ORE_SINK=.25 -- share of a crystal's height set into the rock
local ORE_DELAY=.16 -- seconds after the seal before the first crystal moves
local ORE_STAGGER=.09 -- seconds between crystals
local ORE_RISE=.34 -- seconds each crystal takes to push up
local ORE_SETTLED=ORE_DELAY+ORE_RISE -- (plus the stagger of the last crystal)
local function backOut(t: number): number
 t=math.clamp(t,0,1)
 local k=1.9
 return 1+(k+1)*(t-1)^3+k*(t-1)^2
end
function V:buildGeode(id: number,tier: number,vein: boolean?)
 local c=self.cube.cells[id];local o=self.origin
 local ore=DigCube.ORES[math.clamp(tier,1,#DigCube.ORES)]
 local color=rgb(ore.color)
 local model=Instance.new('Model');model.Name='DigSealedGem'
 local center=o+Vector3.new(c.cx,c.y1,c.cz)
 local random=self.random
 -- The socket: the cell's top scorched dark where the crust came off.
 local socketTone=self:colorAt(c.y1-.01,c.cx,c.cz):Lerp(SHARD_DARK,.62)
 -- A vein's socket is only the patch the crystals stand in (cells are wide).
 local socket=DigCube.grown(c.poly,-.06)
 if vein then
  socket={}
  for _,v in ipairs(c.poly) do table.insert(socket,{c.cx+(v[1]-c.cx)*.5,c.cz+(v[2]-c.cz)*.5}) end
 end
 -- (Its top clear of the biome skin's plane, DigCube.SKIN_LIFT: at .03 the
 -- two z-fought.)
 for _,w in ipairs(DigCube.polyWedges(socket,c.y1+.004,c.y1+DigCube.SKIN_LIFT+.04)) do
  local part=fxPart(model,'OreSocket',socketTone,'WedgePart');part.Material=ROCK;part.MaterialVariant=ROCK_VARIANT
  part.Size=Vector3.new(w.size[1],w.size[2],w.size[3])
  part.CFrame=CFrame.fromMatrix(o+Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
   Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
 end
 -- The glowing root the crystals grow from (the "core" the hit blazes).
 local core={}
 local root={}
 for _,v in ipairs(c.poly) do table.insert(root,{c.cx+(v[1]-c.cx)*.42,c.cz+(v[2]-c.cz)*.42}) end
 for _,w in ipairs(DigCube.polyWedges(root,c.y1+DigCube.SKIN_LIFT+.04,c.y1+DigCube.SKIN_LIFT+.07)) do
  local part=fxPart(model,'GeodeGlow',color:Lerp(Color3.new(1,1,1),.15),'WedgePart');part.Material=Enum.Material.Neon;part.Transparency=1
  part.Size=Vector3.new(w.size[1],w.size[2],w.size[3])
  part.CFrame=CFrame.fromMatrix(o+Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
   Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
  table.insert(core,part)
 end
 -- The crystals: one upright in the middle, the rest leaning out around it.
 local gems=self.ctx.gems
 -- A deposit's crystals grow with its size (DigCube.DEPOSIT): a seam, a
 -- vein, a motherlode you can spot across the field.
 local dep=c.deposit and self.cube.deposits and self.cube.deposits[c.deposit]
 local depSize=dep and DigCube.DEPOSIT.sizes[dep.size]
 local n=math.clamp(ORE_CRYSTALS[1]+math.floor((tier-1)*.6),ORE_CRYSTALS[1],ORE_CRYSTALS[2]-1)+(dep and dep.size-1 or 0)
 local tall=math.clamp(c.radius*.62,ORE_HEIGHT[1],ORE_HEIGHT[2])*(depSize and depSize.scale or 1)
 local pieces={}
 local spin=random:NextNumber(0,math.pi*2)
 for k=1,n do
  local h,base,lean,out
  if k==1 then
   h=tall;out=Vector3.new(math.cos(spin),0,math.sin(spin));base=center;lean=random:NextNumber(0,.12)
  else
   local a=spin+(k-1)/(n-1)*math.pi*2+random:NextNumber(-.35,.35)
   out=Vector3.new(math.cos(a),0,math.sin(a))
   base=center+out*(c.radius*random:NextNumber(.22,.42))
   h=tall*random:NextNumber(.5,.78);lean=random:NextNumber(.32,.62)
  end
  local yaw=random:NextNumber(0,math.pi*2)
  local axis=Vector3.yAxis:Cross(out)
  local tilt=axis.Magnitude>.01 and CFrame.fromAxisAngle(axis.Unit,lean) or CFrame.identity
  local foot=base-Vector3.yAxis*(h*ORE_SINK)
  local frame=CFrame.new(foot)*tilt*CFrame.Angles(0,yaw,0)*CFrame.new(0,h*.5,0)
  local part=gems and gems.make and gems.make(ore.material,h,frame)
  if part then
   part.Name='OreCrystal';part.Parent=model
  else
   -- Without the gem meshes: a glassy prism in the ore's color.
   part=fxPart(model,'OreCrystal',color,'Part');part.Material=Enum.Material.Glass;part.Transparency=.12;part.Reflectance=.25
   part.CastShadow=true;part.Size=Vector3.new(h*.36,h,h*.36);part.CFrame=frame*CFrame.Angles(0,math.pi/4,0)
  end
  table.insert(pieces,{mid=foot,parts={{part=part,rel=CFrame.new(foot):Inverse()*part.CFrame}},phase=random:NextNumber(0,math.pi*2),
   axis=out,depth=h*(1-ORE_SINK)+.15,order=k,height=h})
 end
 -- Hidden in the rock until it pushes up.
 for _,piece in ipairs(pieces) do
  local frame=CFrame.new(piece.mid-Vector3.yAxis*piece.depth)
  for _,q in ipairs(piece.parts) do q.part.CFrame=frame*q.rel end
 end
 local top=o+Vector3.new(c.cx,c.y1+.1,c.cz)
 local anchor=fxPart(model,'GeodeTop',color);anchor.Transparency=1
 anchor.Size=Vector3.new(math.max(.5,c.radius*1.4),.2,math.max(.5,c.radius*1.4));anchor.CFrame=CFrame.new(top)
 local motes,rays,haloImage,glintsMade
 if not self:reduced() then
  motes=Instance.new('ParticleEmitter');motes.Name='GeodeMotes'
  motes.Texture='rbxasset://textures/particles/sparkles_main.dds'
  motes.Color=ColorSequence.new(color:Lerp(Color3.new(1,1,1),.5),color)
  motes.LightEmission=1;motes.LightInfluence=0;motes.Brightness=1.6
  motes.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.25,.22),NumberSequenceKeypoint.new(1,0)})
  motes.Lifetime=NumberRange.new(1.1,1.9);motes.Speed=NumberRange.new(1,2.6);motes.SpreadAngle=Vector2.new(25,25)
  motes.EmissionDirection=Enum.NormalId.Top;motes.Acceleration=Vector3.new(0,.5,0);motes.Drag=.6
  motes.Rotation=NumberRange.new(0,360);motes.RotSpeed=NumberRange.new(-90,90)
  motes.Shape=Enum.ParticleEmitterShape.Box;motes.Rate=24;motes.Parent=anchor
  -- Quick bright glints popping out of the cracks (owner, Nov 22: more glow).
  glintsMade=Instance.new('ParticleEmitter');local glints=glintsMade;glints.Name='GeodeGlints'
  EnergyDisc.configure(glints,.28,.05,1,0,.3)
  glints.LightEmission=1;glints.LightInfluence=0;glints.Brightness=2
  glints.Color=ColorSequence.new(color:Lerp(Color3.new(1,1,1),.6),color)
  glints.Lifetime=NumberRange.new(.22,.45);glints.Speed=NumberRange.new(3,7);glints.SpreadAngle=Vector2.new(70,70)
  glints.EmissionDirection=Enum.NormalId.Top;glints.Acceleration=Vector3.new(0,-14,0);glints.Drag=2
  glints.Shape=Enum.ParticleEmitterShape.Box;glints.Rate=10;glints.Parent=anchor
  -- Four-point stars twinkling on the shell: it reads as precious.
  local twinkle=Instance.new('ParticleEmitter');twinkle.Name='GeodeTwinkle'
  twinkle:SetAttribute('Randomized',true);twinkle:SetAttribute('RoleParticle',true)
  twinkle.Texture='rbxasset://textures/particles/sparkles_main.dds'
  twinkle.Color=ColorSequence.new(Color3.new(1,1,1),color:Lerp(Color3.new(1,1,1),.5))
  twinkle.LightEmission=1;twinkle.LightInfluence=0;twinkle.Brightness=2.4
  twinkle.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.45,.75),NumberSequenceKeypoint.new(1,0)})
  twinkle.Lifetime=NumberRange.new(.28,.45);twinkle.Speed=NumberRange.new(0,0);twinkle.Rotation=NumberRange.new(0,90);twinkle.RotSpeed=NumberRange.new(-40,40)
  twinkle.Shape=Enum.ParticleEmitterShape.Box;twinkle.Rate=3;twinkle.Parent=anchor
  -- A soft halo over the cell, breathing with the glow.
  local halo=Instance.new('BillboardGui');halo.Name='GeodeHalo';halo.LightInfluence=0;halo.Brightness=1.4
  local size=math.max(4,c.radius*3.4);halo.Size=UDim2.fromScale(size,size);halo.MaxDistance=140;halo.Parent=anchor
  local image=Instance.new('ImageLabel');image.BackgroundTransparency=1;image.Image='rbxasset://textures/ui/AvatarExperience/glowLight.png'
  image.ImageColor3=color;image.Size=UDim2.fromScale(1,1);image.ImageTransparency=.5;image.Parent=halo
  haloImage=image
  -- God rays bursting out in every direction (owner, Nov 22): short, each
  -- living a second or two, fading out and coming back pointing elsewhere.
  rays={}
  for k=1,RAY_COUNT do
   local a0=Instance.new('Attachment');a0.Parent=anchor
   local a1=Instance.new('Attachment');a1.Parent=anchor
   local beam=Instance.new('Beam');beam.Attachment0=a0;beam.Attachment1=a1;beam.FaceCamera=true;beam.Segments=4
   beam.Width0=.14;beam.Width1=.75;beam.LightEmission=1;beam.LightInfluence=0;beam.Brightness=1.2
   beam.Color=ColorSequence.new(color:Lerp(Color3.new(1,1,1),.45),color);beam.Transparency=RAY_FADE;beam.Parent=anchor
   table.insert(rays,{beam=beam,from=a0,tip=a1,born=-10,life=1})
  end
 end
 center=o+Vector3.new(c.cx,c.y1+.05,c.cz)
 model.Parent=self.fx
 self.geodes[id]={model=model,pieces=pieces,rays=rays,core=core,halo=haloImage,motes=motes,glints=glintsMade,born=os.clock(),center=center,radius=c.radius,color=color,vein=vein==true,tier=tier,
  settled=self:reduced() and 0 or ORE_SETTLED+ORE_STAGGER*(#pieces-1),risen=0}
 if motes then motes.Enabled=false end
 if glintsMade then glintsMade.Enabled=false end
end
-- Owner, Nov 22 (latest): too much on screen. A sealed gem you are not
-- near sits calm (its glowing cracks, a soft halo, a few motes); the god
-- rays, glints and the full shimmer come on as you get close, so they
-- point you to the one you are heading for instead of lighting up the pit.
local GEODE_NEAR=20
function V:stepGeodes(now: number)
 local still=self:reduced()
 local character=Players.LocalPlayer and Players.LocalPlayer.Character
 local root=character and character:FindFirstChild('HumanoidRootPart')
 local me=root and (root :: any).Position or nil
 for id,g in pairs(self.geodes) do
  if g.leftAt and now-g.leftAt>GEODE_WAIT then self:dropGeode(id);continue end
  if g.opening or (not g.vein and self:landedOn(id,g)) then continue end
  local near=me==nil or (me-g.center).Magnitude<GEODE_NEAR
  -- A vein sits calm in the rock (crystals, a soft glow, a few motes) and
  -- comes alive only while a drone cuts it: shaking harder, rays and glints.
  local cut=g.vein and (self.cellCode[id]~=nil or self.mine[id]~=nil or g.breaking~=nil)
  if g.vein then near=near and cut end
  if near~=g.near then
   g.near=near
   -- (An idle vein has no motes at all: owner, Nov 23, "FAR too cluttered".)
   if g.motes then g.motes.Rate=near and 24 or (g.vein and 0 or 4) end
   if g.glints then g.glints.Rate=near and 10 or 0 end
  end
  local age=now-g.born
  -- Emerging (ORE_*): the crystals push up one by one, then the glow,
  -- motes and rays come on.
  local emerging=age<g.settled
  if emerging then
   for _,piece in ipairs(g.pieces) do
    local u=(age-ORE_DELAY-(piece.order-1)*ORE_STAGGER)/ORE_RISE
    local e=backOut(u)
    if u>=0 and not piece.up then
     piece.up=true
     local tip=piece.mid+Vector3.yAxis*piece.height*.4
     if self.ctx.effects and not self:reduced() then self.ctx.effects.ImpactParticles(piece.mid+Vector3.yAxis*.2,g.color,.45,'CrystalBreak') end
     if self.ctx.audio then self.ctx.audio:play('crystal_impact',tip,{pitch=1.15+.12*piece.order,level=.45}) end
    end
    local frame=CFrame.new(piece.mid-Vector3.yAxis*piece.depth*(1-e))*CFrame.Angles(0,(1-math.clamp(u,0,1))*.5,0)
    for _,q in ipairs(piece.parts) do q.part.CFrame=frame*q.rel end
   end
   local glow=math.clamp((age-ORE_DELAY)/(g.settled-ORE_DELAY),0,1)
   for _,part in ipairs(g.core) do part.Transparency=1-.7*glow end
   if g.halo then g.halo.ImageTransparency=1-.3*glow end
   continue
  end
  if not g.shown then
   -- Done growing: a glint, then the idle shimmer.
   g.shown=true
   if g.motes then g.motes.Enabled=true end
   if g.glints then g.glints.Enabled=true end
   if not self:reduced() then self:lightFlash(g.center+Vector3.yAxis*1.5,g.color,10+g.radius*2,4,.5) end
  end
  -- A fast, tight shiver (owner, Nov 22: less displacement, faster), a
  -- little stronger the longer it waits.
  local eager=math.clamp((age-g.settled)/3,0,1)
  if g.vein then eager=cut and 1 or 0 end
  -- On the rock chunks' stop-motion grid (owner, Nov 22): one new pose per
  -- 8 fps frame, a touch bigger so each step reads.
  local amp=still and 0 or .012+.01*eager
  if g.vein then amp=still and 0 or (g.breaking and .09 or cut and .035 or 0) end
  local frameNow=math.floor(now*RockChunks.FPS)/RockChunks.FPS
  for i,piece in ipairs(g.pieces) do
   local t=frameNow*(30+14*eager)
   local rx=math.noise(t,i*3.1,.5)*2;local rz=math.noise(i*1.7,t,.25)*2
   local dy=math.noise(t,.75,i*2.3)*amp*1.5
   local frame=CFrame.new(piece.mid+Vector3.yAxis*dy)*CFrame.Angles(rx*amp,0,rz*amp)
   for _,q in ipairs(piece.parts) do q.part.CFrame=frame*q.rel end
  end
  local glow=.3-.15*math.sin(now*3.1)
  -- An idle vein is just its crystals in the rock: a faint root, no halo.
  if g.vein and not near then glow=.72 end
  for _,part in ipairs(g.core) do part.Transparency=glow end
  if g.halo then g.halo.ImageTransparency=(g.vein and not near) and 1 or (near and .6 or .78)-.15*math.sin(now*3.1) end
  for _,ray in ipairs(g.rays or {}) do
   if not near then ray.beam.Enabled=false;ray.born=-10;ray.life=1;continue end
   local u=(now-ray.born)/ray.life
   if u>=1 then
    -- A new ray: any direction from flat out to straight up, from a point
    -- on the cell's top.
    ray.born=now+self.random:NextNumber(0,.35);ray.life=self.random:NextNumber(.9,1.8);u=-1
    local az=self.random:NextNumber(0,math.pi*2);local el=math.rad(self.random:NextNumber(-5,85))
    ray.dir=Vector3.new(math.cos(az)*math.cos(el),math.sin(el),math.sin(az)*math.cos(el))
    ray.spin=self.random:NextNumber(-.5,.5)
    ray.length=self.random:NextNumber(2.2,4)
    local off=self.random:NextNumber(0,g.radius*.6)
    ray.base=g.center+Vector3.new(math.cos(az)*off,0,math.sin(az)*off)
   end
   if u<0 then ray.beam.Enabled=false
   else
    ray.beam.Enabled=true
    local env=math.sin(math.pi*u)
    local dir=CFrame.Angles(0,ray.spin*u,0):VectorToWorldSpace(ray.dir)
    ray.from.WorldPosition=ray.base
    ray.tip.WorldPosition=ray.base+dir*ray.length*(.7+.3*env)
    ray.beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1-.6*env),NumberSequenceKeypoint.new(.4,1-.4*env),NumberSequenceKeypoint.new(1,1)})
   end
  end
 end
end
-- Ore veins (owner, Nov 23: "rock ores appear lazily", and the old mining
-- "was a LOT more visible ... ores that were lasered, then broke, and then
-- the crystal popped out"). Every ore cell you can see (DigCube.visible)
-- wears its crystal cluster in the rock before anyone mines it: something
-- to spot and walk the crew to. When rock above an ore cell is cut away the
-- crystals push up out of the fresh surface (the ORE_* emergence). A drone
-- cuts the cell like any other; the cluster shakes while it is cut and
-- bursts with the break (split: op.rich). The server never lists veins: a
-- cell's ore comes from the seed, the same on every client.
local VEIN_NEAR,VEIN_FAR,VEIN_MAX=70,86,24
function V:stepVeins(now: number)
 if DigCube.SEAL_GEMS or not self.cube or now<(self.veinAt or 0) then return end
 self.veinAt=now+.35
 local cube=self.cube
 local first=self.veinCube~=cube
 if first then
  self.veinCube=cube;self.veinIds={};self.veinSeen={}
  -- Rock that is never dug (the holder's 'Fixed' rects, cube-local: under
  -- the hub or an old bed) shows no vein.
  local rects={}
  local fixed=self.holder and self.holder:GetAttribute('Fixed')
  if type(fixed)=='string' then
   for x0,z0,x1,z1 in string.gmatch(fixed,'([%-%d%.]+),([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)') do
    table.insert(rects,{tonumber(x0),tonumber(z0),tonumber(x1),tonumber(z1)})
   end
  end
  for id,c in ipairs(cube.cells) do
   if c.ore>0 then
    local open=true
    for _,r in ipairs(rects) do
     if c.maxX>r[1] and c.minX<r[3] and c.maxZ>r[2] and c.minZ<r[4] then open=false;break end
    end
    if open then table.insert(self.veinIds,id) end
   end
  end
 end
 local character=Players.LocalPlayer and Players.LocalPlayer.Character
 local root=character and character:FindFirstChild('HumanoidRootPart')
 local me=root and (root :: any).Position or nil
 local count=0
 for _,g in pairs(self.geodes) do if g.vein then count+=1 end end
 for _,id in ipairs(self.veinIds) do
  local g=self.geodes[id]
  if cube.removed[id] then
   -- Its own break drops it after the hold (split); anything else, now.
   if g and g.vein and not g.breaking then self:dropGeode(id) end
  elseif not (cube.fixed and cube.fixed[id]) and DigCube.visible(cube,id) then
   local c=cube.cells[id]
   local fresh=not first and not self.veinSeen[id]
   self.veinSeen[id]=true
   local away=me and Vector3.new(self.origin.X+c.cx-me.X,0,self.origin.Z+c.cz-me.Z).Magnitude or 0
   if not g and away<=VEIN_NEAR and count<VEIN_MAX then
    self:buildGeode(id,c.ore,true)
    count+=1
    g=self.geodes[id]
    if g and not fresh then
     -- Already bare when you got here: standing in the rock, no emergence.
     g.born=now-60;g.shown=true
     if g.motes then g.motes.Enabled=true;g.motes.Rate=0 end
     if g.glints then g.glints.Enabled=true;g.glints.Rate=0 end
    end
   elseif g and g.vein and away>VEIN_FAR then self:dropGeode(id) end
  end
 end
end
-- Gem streak (owner, Nov 23; was midair-only, Nov 22): the count of sealed
-- gems opened within DigCube.STREAK_WINDOW seconds of each other. Touching
-- the ground no longer ends it: gems are rarely one hop apart, so a midair
-- rule almost never chained. The server counts the same window and pays it.
function V:geodeCombo(): number
 local now=os.clock()
 if now-(self.comboAt or -10)>DigCube.STREAK_WINDOW then self.combo=0 end
 self.combo=(self.combo or 0)+1;self.comboAt=now
 return self.combo
end
function V:stepCombo(now: number)
 if (self.combo or 0)>0 and now-(self.comboAt or -10)>DigCube.STREAK_WINDOW then self.combo=0 end
 if (self.combo or 0)==0 then
  if self.walkBonus then self:endWalkBonus() end
  self.comboPower=nil
 end
end
-- Your own landing on your sealed cell, seen here first: the game freezes
-- this very frame (the freeze is the pause, owner Nov 22), the break plays
-- locally, and the server is asked to open it (it launches the gem).
local LANDING_SPEED=8
function V:landedOn(id: number,g: any): boolean
 local player=Players.LocalPlayer
 -- Yours, or public (owner 0: its owner left or stopped digging): anyone may open it.
 local owner=self.geodeOwner[id]
 if g.leftAt or g.opening or self.localOpened[id] or not player or (owner~=player.UserId and owner~=0) then return false end
 local character=player.Character
 local root=character and character:FindFirstChild('HumanoidRootPart')
 local c=self.cube.cells[id]
 if not root or not root:IsA('BasePart') or not c then return false end
 if root.AssemblyLinearVelocity.Y>-LANDING_SPEED then return false end
 local l=root.Position-self.origin
 local above=l.Y-c.y1
 if math.sqrt((l.X-c.cx)^2+(l.Z-c.cz)^2)>c.radius+1.2 or above<1-(c.y1-c.y0) or above>5.5 then return false end
 self.localOpened[id]=true
 self.ctx.command:FireServer('DigOpen',{id=id,chunk=self.holder and self.holder:GetAttribute('Chunk') or nil})
 DigCube.remove(self.cube,id)
 self:split({kind='c',cells={id},tier=g.tier or 1,treasure=g.treasure==true,geode=true,partial=false,flag='G',removes={id}},os.clock())
 return true
end
-- The sealed cell's explosion (owner, Nov 22: much better, LOTS more
-- particles, some lingering, some quick). On top of the gem break: quick
-- hot sparks and streaks, two more waves of the gem burst, the 3D streak
-- fireworks, two more rings, and a cloud of glitter that hangs and drifts
-- for a few seconds. The real rubble replaced the tumbling stand-ins.
function V:geodeBlast(at: Vector3,ground: number,color: Color3,light: Color3,tier: number,weight: number,serverNow: number)
 local ctx=self.ctx
 -- Fewer on the first opening of a combo, more each step.
 weight*=self.comboPower or 1
 local holder=fxPart(self.fx,'GeodeBlast',color);holder.Transparency=1;holder.Size=Vector3.new(2,1,2);holder.Position=at
 local function emitter(name: string): ParticleEmitter
  local p=Instance.new('ParticleEmitter');p.Name=name;p.Enabled=false;p.Rate=0;p.LightInfluence=0
  p.Shape=Enum.ParticleEmitterShape.Sphere;p.Parent=holder
  return p
 end
 local quick=emitter('QuickSparks')
 -- Dust-sized (owner, Nov 22: "a LOT smaller, more like dust").
 EnergyDisc.configure(quick,.11,.05,1,0,.35)
 quick.LightEmission=1;quick.Brightness=2.4;quick.Color=ColorSequence.new(light,color)
 quick.Lifetime=NumberRange.new(.18,.4);quick.Speed=NumberRange.new(30,55);quick.SpreadAngle=Vector2.new(180,180)
 quick.Drag=4;quick.Acceleration=Vector3.new(0,-20,0)
 quick:Emit(math.floor(60*weight))
 local streaks=emitter('Streaks')
 streaks.Texture='rbxasset://textures/particles/sparkles_main.dds';streaks.LightEmission=1;streaks.Brightness=2
 streaks.Color=ColorSequence.new(Color3.new(1,1,1),color);streaks.Squash=NumberSequence.new(-2.2)
 streaks.Orientation=Enum.ParticleOrientation.VelocityParallel
 streaks.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.15),NumberSequenceKeypoint.new(1,0)})
 streaks.Lifetime=NumberRange.new(.3,.55);streaks.Speed=NumberRange.new(24,40);streaks.SpreadAngle=Vector2.new(180,180);streaks.Drag=3
 streaks:Emit(math.floor(36*weight))
 local linger=emitter('LingeringGlitter')
 linger.Texture='rbxasset://textures/particles/sparkles_main.dds';linger.LightEmission=1;linger.Brightness=1.6
 linger.Color=ColorSequence.new(light,color)
 linger.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.1,.1),NumberSequenceKeypoint.new(.8,.07),NumberSequenceKeypoint.new(1,0)})
 linger.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.7,.2),NumberSequenceKeypoint.new(1,1)})
 linger.Lifetime=NumberRange.new(2.4,4.2);linger.Speed=NumberRange.new(6,16);linger.SpreadAngle=Vector2.new(180,180)
 linger.Drag=3.2;linger.Acceleration=Vector3.new(0,-.8,0);linger.Rotation=NumberRange.new(0,360);linger.RotSpeed=NumberRange.new(-120,120)
 linger:Emit(math.floor(70*weight))
 local motes=emitter('LingeringMotes')
 EnergyDisc.configure(motes,.09,.2,1,.2,.3)
 motes.LightEmission=.9;motes.Brightness=1.5;motes.Color=ColorSequence.new(color)
 motes.Lifetime=NumberRange.new(1.8,3.2);motes.Speed=NumberRange.new(4,10);motes.SpreadAngle=Vector2.new(180,180)
 motes.Drag=2.5;motes.Acceleration=Vector3.new(0,1.2,0)
 motes:Emit(math.floor(30*weight))
 task.delay(4.5,function() holder:Destroy() end)
 local k=1+tier*.2
 if ctx.effects then
  for i,delay in ipairs({.06,.18}) do
   task.delay(delay,function()
    ctx.effects.ImpactParticles(at+Vector3.yAxis*(.4*i),i==1 and color or light,k*.45,'GemReward')
    ctx.effects.Pulse(Vector3.new(at.X,ground+.1+i*.05,at.Z),i==1 and light or color,.5,(6+tier*2+i*3)*weight,.5+.1*i)
   end)
  end
  ctx.effects.ImpactParticles(at,light,k*.5,'CrystalBreak',nil,color,nil,1.3)
 end
 if ctx.impact then
  ctx.impact:fireworks(at,ground,color,(1.4+tier*.15)*.9*weight,serverNow,16)
 end
end
-- The sealed cell during the full-game freeze (u: 0 at the landing, 1 at
-- the break). Sakurai's hit-stop shake: biggest at the start, shrinking to
-- the end. The pieces also strain apart a little, the glow under them goes
-- full and every ray flares wider, so the stillness around it is clearly
-- holding its breath.
function V:tenseGeode(id: number,u: number)
 local g=self.geodes[id]
 if not g then return end
 -- Frantic (owner, Nov 22): a big, fast, random shake every frame for the
 -- whole freeze, easing only a little toward the break.
 local power=self.comboPower or 1
 local amp=.17*(1-.35*u)*(.45+.4*power)
 local t=os.clock()*97
 for i,piece in ipairs(g.pieces) do
  local out=Vector3.new(piece.mid.X-g.center.X,0,piece.mid.Z-g.center.Z)
  out=out.Magnitude>.05 and out.Unit or Vector3.zero
  local jitter=Vector3.new(math.noise(t,i*1.3,.1),math.noise(i*2.1,t,.6)*.6,math.noise(.4,i*.9,t))*amp
  local frame=CFrame.new(piece.mid+out*(.18*u)+jitter)*CFrame.Angles(math.noise(t,i,.9)*amp,math.noise(i,t,.3)*amp*.6,math.noise(i,.2,t)*amp)
  for _,q in ipairs(piece.parts) do q.part.CFrame=frame*q.rel end
 end
 -- Hit (owner, Nov 22): the ore blazes brighter at once, its light floods
 -- the pit, the rays shoot out much longer and 1-4 long bolts fork away.
 local white=Color3.new(1,1,1)
 for _,part in ipairs(g.core) do part.Transparency=0;part.Color=(g.color or white):Lerp(white,.35+.25*u) end
 for _,piece in ipairs(g.pieces) do for _,q in ipairs(piece.parts) do
  if not q.lit then q.lit=q.part.Color;q.part.Color=q.lit:Lerp(g.color or white,.35) end
 end end
 if not g.hitLight then
  local light=Instance.new('PointLight');light.Name='GeodeHitLight';light.Shadows=false
  light.Color=(g.color or white):Lerp(white,.3);light.Range=16;light.Brightness=3
  local holder=g.model and g.model:FindFirstChild('GeodeTop')
  if holder then light.Parent=holder;g.hitLight=light end
 end
 if g.hitLight then g.hitLight.Brightness=3*(1-.3*u)*power;g.hitLight.Range=10+6*power end
 self:arcs(g,u)
 if g.halo then
  g.halo.ImageTransparency=.15-.15*u
  local gui=g.halo.Parent
  if gui and gui:IsA('BillboardGui') then
   g.haloSize=g.haloSize or gui.Size
   local grow=1+(.6+.6*u)*power
   gui.Size=UDim2.fromScale(g.haloSize.X.Scale*grow,g.haloSize.Y.Scale*grow)
  end
 end
 for _,ray in ipairs(g.rays or {}) do
  if ray.dir and ray.base then
   ray.beam.Enabled=true
   ray.beam.Width1=.75*(1.6+1.4*u)
   ray.tip.WorldPosition=ray.base+ray.dir*(ray.length or 3)*(1+(1.4+2.1*u)*power)
   ray.beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.35-.3*u),NumberSequenceKeypoint.new(.4,.55-.3*u),NumberSequenceKeypoint.new(1,1)})
  end
 end
end
-- Electric arcs out of the sealed cell during the freeze (owner, Nov 22):
-- short jagged bolts (about the cell's size, 1.8 to 3.6 studs) that
-- re-strike every frame or two, from the cell's middle out in all
-- directions, then crackle on for a moment after the break.
local ARC_COUNT,ARC_SEGMENTS,ARC_AFTER=5,5,.35
local LONG_SEGMENTS=10 -- the 1-4 extra long bolts of a hit
function V:arcs(g: any,u: number)
 if self:reduced() then return end
 local set=self.arcSet
 if not set or set.geode~=g then
  if set then set.anchor:Destroy() end
  local anchor=fxPart(self.fx,'GeodeArcs',g.color or FLASH);anchor.Transparency=1;anchor.Size=Vector3.one*.05;anchor.Position=g.center
  local power=self.comboPower or 1
  local bolts={}
  for b=1,math.clamp(math.floor(1.5+2.6*power+.5),2,ARC_COUNT+2) do
   local points={}
   for i=0,ARC_SEGMENTS do local a=Instance.new('Attachment');a.Parent=anchor;points[i]=a end
   local beams={}
   for i=1,ARC_SEGMENTS do
    local beam=Instance.new('Beam');beam.Attachment0=points[i-1];beam.Attachment1=points[i];beam.FaceCamera=true;beam.Segments=1
    beam.LightEmission=1;beam.LightInfluence=0;beam.Brightness=1.8
    beam.Color=ColorSequence.new(Color3.new(1,1,1):Lerp(g.color or FLASH,.35))
    local w=.16*(1-(i-1)/ARC_SEGMENTS)+.04;beam.Width0=w;beam.Width1=w*.8;beam.Parent=anchor
    beams[i]=beam
   end
   bolts[b]={points=points,beams=beams}
  end
  -- 1-4 extra long bolts, each in its own random direction for this hit.
  local long={}
  -- None on the first opening of a combo, then one more each step (max 4).
  for _=1,math.clamp(math.floor((power-.45)/.27+.5),0,4) do
   local points={}
   for i=0,LONG_SEGMENTS do local a=Instance.new('Attachment');a.Parent=anchor;points[i]=a end
   local beams={}
   for i=1,LONG_SEGMENTS do
    local beam=Instance.new('Beam');beam.Attachment0=points[i-1];beam.Attachment1=points[i];beam.FaceCamera=true;beam.Segments=1
    beam.LightEmission=1;beam.LightInfluence=0;beam.Brightness=2.2
    beam.Color=ColorSequence.new(Color3.new(1,1,1):Lerp(g.color or FLASH,.25))
    local w=.26*(1-(i-1)/LONG_SEGMENTS)+.05;beam.Width0=w;beam.Width1=w*.85;beam.Parent=anchor
    beams[i]=beam
   end
   local az=self.random:NextNumber(0,math.pi*2);local el=math.rad(self.random:NextNumber(5,55))
   table.insert(long,{points=points,beams=beams,dir=Vector3.new(math.cos(az)*math.cos(el),math.sin(el),math.sin(az)*math.cos(el)),length=self.random:NextNumber(11,19)})
  end
  set={geode=g,anchor=anchor,bolts=bolts,long=long,strikeAt=0};self.arcSet=set
 end
 local now=os.clock()
 set.untilAt=now+ARC_AFTER
 if now<set.strikeAt then return end
 set.strikeAt=now+1/45
 for b,bolt in ipairs(set.bolts) do
  local on=self.random:NextNumber()<.85
  local az=self.random:NextNumber(0,math.pi*2);local el=math.rad(self.random:NextNumber(-15,70))
  local dir=Vector3.new(math.cos(az)*math.cos(el),math.sin(el),math.sin(az)*math.cos(el))
  local side=dir:Cross(Vector3.yAxis);side=side.Magnitude>.05 and side.Unit or Vector3.xAxis
  local up=side:Cross(dir).Unit
  local length=math.clamp((g.radius or 2)*self.random:NextNumber(.6,1),1.8,3.6)*(1+.2*u)
  local from=g.center+Vector3.yAxis*.2
  for i=0,ARC_SEGMENTS do
   local f=i/ARC_SEGMENTS
   local kink=(i==0 or i==ARC_SEGMENTS) and 0 or .35*math.sin(f*math.pi)
   bolt.points[i].WorldPosition=from+dir*length*f+side*self.random:NextNumber(-kink,kink)+up*self.random:NextNumber(-kink,kink)
  end
  for _,beam in ipairs(bolt.beams) do beam.Enabled=on end
 end
 -- The long bolts keep their direction and re-kink every strike, reaching
 -- further as the freeze builds.
 for _,bolt in ipairs(set.long or {}) do
  local side=bolt.dir:Cross(Vector3.yAxis);side=side.Magnitude>.05 and side.Unit or Vector3.xAxis
  local up=side:Cross(bolt.dir).Unit
  local length=bolt.length*(.75+.25*u)
  local from=g.center+Vector3.yAxis*.3
  for i=0,LONG_SEGMENTS do
   local f=i/LONG_SEGMENTS
   local kink=(i==0) and 0 or .9*math.sin(f*math.pi)+.2
   bolt.points[i].WorldPosition=from+bolt.dir*length*f+side*self.random:NextNumber(-kink,kink)+up*self.random:NextNumber(-kink,kink)
  end
  for _,beam in ipairs(bolt.beams) do beam.Enabled=true end
 end
end
function V:stepArcs(now: number)
 local set=self.arcSet
 if not set then return end
 if now>=set.untilAt then set.anchor:Destroy();self.arcSet=nil;return end
 -- After the break the arcs keep crackling from where the cell was.
 if now>=set.strikeAt then
  set.strikeAt=now+1/30
  local fade=(set.untilAt-now)/ARC_AFTER
  local all=table.clone(set.bolts)
  for _,bolt in ipairs(set.long or {}) do table.insert(all,bolt) end
  for _,bolt in ipairs(all) do
   local on=self.random:NextNumber()<fade
   for i=0,#bolt.points do
    if i>0 then bolt.points[i].WorldPosition+=Vector3.new(self.random:NextNumber(-.15,.15),self.random:NextNumber(-.15,.15),self.random:NextNumber(-.15,.15)) end
   end
   for _,beam in ipairs(bolt.beams) do beam.Enabled=on end
  end
 end
end
-- Straight up when your sealed gem breaks under you (client-owned physics).
-- Each gem opened midair bounces you higher and walks you a little faster
-- (owner, Nov 22): 52 studs/s up, +10 a step (max 105), and +1.5 walk
-- speed a step (max +8) until the combo ends (stepCombo takes it back).
local BOUNCE_BASE,BOUNCE_STEP,BOUNCE_MAX=52,10,105
local SPEED_STEP,SPEED_MAX=1.5,8
function V:bounce(at: Vector3,combo: number?)
 local character=Players.LocalPlayer and Players.LocalPlayer.Character
 local root=character and character:FindFirstChild('HumanoidRootPart')
 if not root or not root:IsA('BasePart') then return end
 local offset=root.Position-at
 if Vector3.new(offset.X,0,offset.Z).Magnitude>9 or math.abs(offset.Y)>10 then return end
 local n=combo or 1
 local v=root.AssemblyLinearVelocity
 root.AssemblyLinearVelocity=Vector3.new(v.X*.25,math.min(BOUNCE_MAX,BOUNCE_BASE+BOUNCE_STEP*(n-1)),v.Z*.25)
 local humanoid=character:FindFirstChildOfClass('Humanoid')
 if humanoid then
  local want=math.min(SPEED_MAX,SPEED_STEP*n)
  local add=want-(self.walkBonus or 0)
  if add>0 then humanoid.WalkSpeed+=add;self.walkBonus=want;self.walkHumanoid=humanoid end
 end
end
function V:endWalkBonus()
 local humanoid=self.walkHumanoid
 if humanoid and self.walkBonus and humanoid.Parent then humanoid.WalkSpeed=math.max(0,humanoid.WalkSpeed-self.walkBonus) end
 self.walkBonus=nil;self.walkHumanoid=nil
end

function V:banner(at: Vector3,text: string,color: Color3,big: number?)
 local anchor=fxPart(self.fx,'DigReveal',color);anchor.Transparency=1;anchor.Size=Vector3.one*.1;anchor.Position=at+Vector3.yAxis*2
 local k=big or 1
 local gui=Instance.new('BillboardGui');gui.Size=UDim2.fromOffset(200*k,52*k);gui.AlwaysOnTop=true;gui.LightInfluence=0
 gui.MaxDistance=140;gui.Adornee=anchor;gui.Parent=anchor
 local label=Instance.new('TextLabel');label.BackgroundTransparency=1;label.Size=UDim2.fromScale(1,1)
 label.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold);label.TextScaled=true;label.Text=text;label.TextColor3=color
 label.TextStrokeTransparency=0;label.TextStrokeColor3=Color3.fromRGB(20,16,30);label.Parent=gui
 local scale=Instance.new('UIScale');scale.Scale=.2;scale.Parent=gui
 table.insert(self.banners,{anchor=anchor,label=label,scale=scale,at=os.clock(),from=anchor.Position})
end

function V:stepSplits(now: number)
 for i=#self.banners,1,-1 do
  local b=self.banners[i];local t=now-b.at
  if t>=1.6 then b.anchor:Destroy();table.remove(self.banners,i)
  else
   b.scale.Scale=t<.18 and .2+1.1*(t/.18) or 1.3-.3*math.clamp((t-.18)/.15,0,1)
   b.anchor.Position=b.from+Vector3.yAxis*(t*1.4)
   local fade=math.clamp((t-1.1)/.5,0,1)
   b.label.TextTransparency=fade;b.label.TextStrokeTransparency=fade
  end
 end
end

-- Digging beams are drawn by the field mining beam (Presentation), so they
-- charge up and start like every other drone's: beamTarget hands it a
-- hidden landing plate at the drone's cut. This view adds, where the beam
-- touches the rock, sparks in the beam's own color; and under every drone
-- over the cube a red targeting line, straight
-- down along its beam, ending in a soft dot that tightens and brightens
-- while the drone charges and pulses while it cuts.
local SIGHT=Color3.fromRGB(255,56,72)
local SIGHT_HOT=Color3.fromRGB(255,170,176)
local DOT='rbxasset://textures/ui/VR/circleWhite.png'
local SIGHT_FADE=NumberSequence.new({NumberSequenceKeypoint.new(0,.92),NumberSequenceKeypoint.new(.45,.5),NumberSequenceKeypoint.new(1,.12)})
local SIGHT_GLOW=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.88),NumberSequenceKeypoint.new(1,.7)})
-- The style code a drone digs with: its DigOp's code, else its role's.
local function digCode(source: Instance): string
 local key=source:GetAttribute('DigOp')
 local code=type(key)=='string' and string.match(key,'~(%u)') or nil
 if code and DigCube.STYLES_BY_CODE[code] then return code end
 return V.style(source:GetAttribute('Role')).code
end
function V:beamTarget(source: Instance): BasePart?
 local id=source:GetAttribute('DroneId')
 local key=source:GetAttribute('DigOp');local point=source:GetAttribute('DigPoint')
 local beam=type(id)=='string' and self.beams[id]
 -- Only beam roles cut with the mining beam; shots, slams, volleys and
 -- pulses draw their own attack.
 if not beam or not self.cube or type(key)~='string' or key=='' or typeof(point)~='Vector3' or DigCube.style(digCode(source)).kernel~='beam' then
  if beam and beam.plate then beam.plate.Transparency=1 end
  return nil
 end
 if not beam.plate then
  local plate=fxPart(self.fx,'DigBeamTarget',SIGHT);plate.Size=Vector3.new(4,.1,4)
  beam.plate=plate
 end
 beam.plate.Transparency=.995
 beam.plate.CFrame=CFrame.new(point+Vector3.yAxis*.05)
 beam.plateAt=os.clock()
 return beam.plate
end
function V:newBeam(color: Color3,mine: boolean,role: string?)
 local root=fxPart(self.fx,'DigSight',SIGHT);root.Transparency=1;root.Size=Vector3.one*.05
 local a=Instance.new('Attachment');a.Name='From';a.Parent=root
 local b=Instance.new('Attachment');b.Name='To';b.Parent=root
 local function line(name: string,width: number,fade: NumberSequence)
  local r=Instance.new('Beam');r.Name=name;r.Attachment0=a;r.Attachment1=b;r.FaceCamera=true;r.Segments=1
  r.Width0=width*.7;r.Width1=width;r.Color=ColorSequence.new(SIGHT,SIGHT_HOT);r.Transparency=fade
  r.LightEmission=1;r.LightInfluence=0;r.Brightness=1.4;r.Enabled=false;r.Parent=root
  return r
 end
 local core=line('SightLine',mine and .07 or .05,SIGHT_FADE)
 local glow=line('SightGlow',mine and .3 or .2,SIGHT_GLOW)
 local gui=Instance.new('BillboardGui');gui.Name='SightDot';gui.Adornee=root;gui.LightInfluence=0
 gui.Size=UDim2.new(1,0,1,0);gui.MaxDistance=120;gui.Enabled=false;gui.Parent=root
 local halo=Instance.new('ImageLabel');halo.BackgroundTransparency=1;halo.Image=DOT;halo.ImageColor3=SIGHT
 halo.ImageTransparency=.72;halo.AnchorPoint=Vector2.new(.5,.5);halo.Position=UDim2.fromScale(.5,.5);halo.Size=UDim2.fromScale(1,1);halo.Parent=gui
 local dot=Instance.new('ImageLabel');dot.BackgroundTransparency=1;dot.Image=DOT;dot.ImageColor3=SIGHT_HOT
 dot.ImageTransparency=.05;dot.AnchorPoint=Vector2.new(.5,.5);dot.Position=UDim2.fromScale(.5,.5);dot.Size=UDim2.fromScale(.32,.32);dot.Parent=gui
 local sparks=Instance.new('ParticleEmitter');sparks.Name='Contact'
 EnergyDisc.configure(sparks,.3,.05,1,0,.35)
 sparks.LightEmission=.6;sparks.LightInfluence=0;sparks.Brightness=1.4
 sparks.Color=ColorSequence.new(color:Lerp(BEAM_CORE,.3),color)
 sparks.EmissionDirection=Enum.NormalId.Top;sparks.SpreadAngle=Vector2.new(65,65)
 sparks.Speed=NumberRange.new(6,13);sparks.Lifetime=NumberRange.new(.2,.42);sparks.Drag=2
 sparks.Acceleration=Vector3.new(0,-26,0);sparks.Rate=mine and 7 or 3;sparks.Enabled=false;sparks.Parent=b
 -- The drone type's own particle look (FunFX.ROLE_PARTICLE).
 if self.ctx.styleParticle then pcall(self.ctx.styleParticle,sparks,role) end
 return {root=root,a=a,b=b,core=core,glow=glow,gui=gui,halo=halo,dot=dot,sparks=sparks,mine=mine,tint=color,edge=color,on=false}
end
function V:hideBeam(beam: any)
 if not beam.on then return end
 beam.on=false;beam.core.Enabled=false;beam.glow.Enabled=false;beam.gui.Enabled=false;beam.sparks.Enabled=false
end
-- Every frame per drone. `accent` is the drone's secondary color (its cube
-- look); the attack color is the role's primary (V.primaryColor).
function V:droneBeam(source: Instance,from: Vector3,now: number,accent: Color3?)
 local id=source:GetAttribute('DroneId')
 if type(id)~='string' or not self.cube then return end
 local primary=V.primaryColor(source:GetAttribute('Role'))
 local edge=accent or primary
 local beam=self.beams[id]
 if not beam then
  local player=Players.LocalPlayer
  beam=self:newBeam(primary,player~=nil and source:GetAttribute('Owner')==player.UserId,source:GetAttribute('Role'))
  self.beams[id]=beam
 end
 local clock=os.clock() -- the step functions run on os.clock; `now` here is server time
 beam.seen=clock
 if beam.tint~=primary or beam.edge~=edge then
  beam.tint=primary;beam.edge=edge;beam.sparks.Color=ColorSequence.new(primary:Lerp(BEAM_CORE,.3),edge)
 end
 local key=source:GetAttribute('DigOp')
 local ids=type(key)=='string' and string.match(key,'^c([%d%.]+)') or nil
 local code=digCode(source)
 local style=DigCube.style(code)
 local state=source:GetAttribute('State')
 local digMining=source:GetAttribute('DigMining')==true
 local alive=(source:GetAttribute('HP') or 1)>0
 local point=source:GetAttribute('DigPoint')
 -- The dig this drone was last on, before this frame. The slam or pulse
 -- that breaks a chunk replicates together with DigOp cleared (digBreak
 -- drops the job in the same tick), or already with the next job's key.
 local lastKey,lastPoint=beam.key,beam.lastPoint
 local recent=ids~=nil or clock-(beam.digAt or -10)<.5
 -- Remember which cells each drone is cutting (its role and colors), and
 -- which are this player's own: their breaks get the pause and the combo.
 if ids and beam.key~=key then
  beam.key=key
  for _,cell in ipairs(DigCube.parseKey(ids)) do
   self.cellColor[cell]=primary;self.cellCode[cell]=code;self.cellAccent[cell]=edge
   if beam.mine then self.mine[cell]=true end
  end
 end
 if ids then
  beam.digAt=clock
  if typeof(point)=='Vector3' then beam.lastPoint=point end
 end
 -- Where a slam or pulse seen this frame landed: the chunk it broke when
 -- the dig cleared or moved on this frame, else the current DigPoint.
 local moved=ids==nil or (lastKey~=nil and lastKey~=key)
 local hitPoint=(moved and lastPoint) or (typeof(point)=='Vector3' and point) or nil
 -- A Charger's slam lands (ImpactSerial) and a Lancer pulse fires
 -- (MinePulseSerial): the piece jolts down. First sight only records them.
 local impactSerial=source:GetAttribute('ImpactSerial') or 0
 local slam=beam.impactSerial~=nil and impactSerial~=beam.impactSerial and code=='C' and recent
 beam.impactSerial=impactSerial
 local pulseSerial=source:GetAttribute('MinePulseSerial') or 0
 local pulse=beam.pulseSerial~=nil and pulseSerial~=beam.pulseSerial and PULSE_CODES[code]==true and recent
  and workspace:GetServerTimeNow()-(source:GetAttribute('MinePulseAt') or 0)<.5
 beam.pulseSerial=pulseSerial
 if ids and not moved and (slam or pulse) then
  -- (a hit that broke the last chunk does not jolt the next one)
  local job=self.cracks[ids]
  if job then
   if slam then job.slamAt=clock end
   if pulse then job.pulseAt=clock end
   if pulse and code=='G' then
    -- each slash crosses the last at a new angle
    beam.cuts=(beam.cuts or 0)+1
    beam.cutDir=Vector3.new(math.cos(beam.cuts*2.2+(beam.seed or 0)),0,math.sin(beam.cuts*2.2+(beam.seed or 0)))
    job.cutDirs=job.cutDirs or {};table.insert(job.cutDirs,beam.cutDir)
   end
  end
 end
 -- Every slam lands heavy; one that broke its chunk leaves the big wave to the break.
 if slam then self:slamHit(hitPoint or from,beam.mine,not moved) end
 -- Stage cracks on the chunk this drone is cutting. The outline pulses
 -- while it works on it: the beam, or any other attack once it is there.
 if ids and alive then
  local cutting=digMining or (style.kernel~='beam' and state~='Travel')
  self:crackStage(ids,source:GetAttribute('DigProgress') or 0,clock,primary,beam.mine,cutting,code,source)
 end
 -- Only over the cube, alive and not in a menu pause.
 local l=from-self.origin
 local W=self.cube.width
 alive=alive and state~='Destroyed' and source:GetAttribute('WorkPaused')~=true
 if not alive or l.X<-3 or l.X>W+3 or l.Z<-3 or l.Z>W+3 or l.Y<-2 then self:hideBeam(beam);return end
 -- Straight down, like the beam: where it would cut.
 if now>=(beam.rayAt or 0) or not beam.tip then
  beam.rayAt=now+.06
  local rock=self.holder and self.holder:FindFirstChild('Rock')
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances=rock and {rock} or {}
  local hit=rock and workspace:Raycast(from,Vector3.new(0,-(l.Y+6),0),params)
  beam.tip=hit and hit.Position or Vector3.new(from.X,self.origin.Y,from.Z)
 end
 local tip=Vector3.new(from.X,beam.tip.Y,from.Z)
 if pulse then
  if code=='G' then self:slashShot(hitPoint or tip,beam.cutDir,beam.mine)
  elseif code=='V' then self:boltShot(from-Vector3.yAxis*.6,hitPoint or tip,beam.mine,1)
  else self:pulseShot(from,hitPoint or tip,primary,edge,beam.mine) end
 end
 if from.Y-tip.Y<.4 then self:hideBeam(beam);return end
 local locked=ids~=nil
 local cutting=locked and digMining
 local charging=locked and (state=='Warmup' or state=='BreakerWindup')
 if not beam.on then beam.on=true end
 -- The red targeting laser shows only while the drone charges, right before
 -- it fires (or a Charger winds up); then the real attack takes its place.
 -- No sightline any more (owner, Nov 22: "you can probably remove it
 -- altogether"): the red targeting line and dot never show; the charge-up
 -- and the attack itself say where a drone is about to hit.
 if beam.core.Enabled or beam.glow.Enabled or beam.gui.Enabled then beam.core.Enabled=false;beam.glow.Enabled=false;beam.gui.Enabled=false end
 beam.root.CFrame=CFrame.new(tip+Vector3.yAxis*.05)
 beam.a.Position=from-tip
 local size,core,halo
 if cutting then
  local wave=.5+.5*math.sin(now*14)
  size=.9+.15*wave;core=.0;halo=.6-.15*wave
 elseif charging then
  local start=source:GetAttribute('WarmupStart') or 0
  local length=math.max(.05,source:GetAttribute('WarmupDuration') or .8)
  local q=math.clamp((workspace:GetServerTimeNow()-start)/length,0,1)
  size=1.5-.7*q;core=.35-.33*q;halo=.85-.3*q
 elseif locked then
  size=1.1;core=.2;halo=.75
 else
  size=.7;core=.45;halo=.88
 end
 beam.gui.Size=UDim2.new(size,0,size,0);beam.dot.ImageTransparency=core;beam.halo.ImageTransparency=halo
 beam.core.Transparency=locked and SIGHT_FADE or SIGHT_GLOW
 -- Where the beam touches the rock: a steady stream of sparks in the role's
 -- color fading to the drone's accent. The contact glow and light come from
 -- the mining beam itself; the old extra chips and rings only added noise.
 local sparking=cutting and not self:reduced()
 if beam.sparks.Enabled~=sparking then beam.sparks.Enabled=sparking end
end
function V:stepBeams(now: number)
 for id,beam in pairs(self.beams) do
  local idle=now-(beam.seen or 0)
  if idle>.3 then self:hideBeam(beam) end
  if beam.plate and now-(beam.plateAt or 0)>.3 then beam.plate.Transparency=1 end
  if idle>20 then beam.root:Destroy();if beam.plate then beam.plate:Destroy() end;self.beams[id]=nil end
 end
end
-- The Lancer's pulse laser (owner's reference video, "squash, stretch,
-- shake"): a thin white needle stabs down, stretches in a few frames to a fat
-- core (white inside, the role's color around it, a red and a cyan fringe to
-- either side), shakes sideways while fat, holds, squashes to a hairline and
-- is gone, all in about a third of a second. Where it lands: a hollow square
-- shock frame (turned 45 degrees) grows and fades, quick gold sparks, a small
-- dark crater, and a line of tiny motes lingers and drifts where the beam
-- was. Kept dim (low light emission, no full-screen flash). At most six shots
-- live; their parts are pooled and reused.
local SHOT={MAX=6,LIFE=.34,BUSY=.64,NEEDLE=.035,FAT=.08,HOLD=.2,SQUASH=.3,WIDTH=1.1,HAIR=.03,SHAKE=.12,FRINGE=.12,
 WHITE=Color3.fromRGB(255,252,240),RED=Color3.fromRGB(255,70,86),CYAN=Color3.fromRGB(70,226,255),
 GOLD=Color3.fromRGB(255,206,110),SCORCH=Color3.fromRGB(22,24,42)}
function V:shotRig(): any
 local root=fxPart(self.fx,'LancerShot',SHOT.WHITE);root.Transparency=1;root.Size=Vector3.one*.05
 local function attach(): Attachment local a=Instance.new('Attachment');a.Parent=root;return a end
 local rig={root=root,top=attach(),bottom=attach(),redTop=attach(),redBottom=attach(),cyanTop=attach(),cyanBottom=attach(),at=-10,idle=true}
 local function ray(name: string,a0: Attachment,a1: Attachment,color: Color3,z: number): Beam
  local b=Instance.new('Beam');b.Name=name;b.Attachment0=a0;b.Attachment1=a1;b.FaceCamera=true;b.Segments=1
  b.Color=ColorSequence.new(color);b.LightEmission=.25;b.LightInfluence=0;b.Brightness=1;b.ZOffset=z
  b.Enabled=false;b.Parent=root
  return b
 end
 rig.core=ray('Core',rig.top,rig.bottom,SHOT.WHITE,.02)
 rig.mid=ray('Mid',rig.top,rig.bottom,SHOT.WHITE,.01)
 rig.red=ray('FringeRed',rig.redTop,rig.redBottom,SHOT.RED,0)
 rig.cyan=ray('FringeCyan',rig.cyanTop,rig.cyanBottom,SHOT.CYAN,0)
 rig.frame={}
 for i=1,4 do local side=fxPart(self.fx,'LancerFrame',SHOT.WHITE);side.Transparency=1;side.Size=Vector3.new(.1,.03,.1);rig.frame[i]=side end
 local crater=fxPart(self.fx,'LancerCrater',SHOT.SCORCH);crater.Shape=Enum.PartType.Cylinder;crater.Transparency=1;crater.Size=Vector3.new(.04,.1,.1)
 rig.crater=crater
 local spot=fxPart(self.fx,'LancerSparks',SHOT.GOLD);spot.Transparency=1;spot.Size=Vector3.one*.3
 local sparks=Instance.new('ParticleEmitter');sparks.Name='Sparks'
 EnergyDisc.configure(sparks,.24,.05,1,0,.3)
 sparks.LightEmission=.5;sparks.LightInfluence=0;sparks.Brightness=1.2;sparks.Enabled=false;sparks.Rate=0
 sparks.EmissionDirection=Enum.NormalId.Top;sparks.SpreadAngle=Vector2.new(75,75)
 sparks.Speed=NumberRange.new(10,20);sparks.Lifetime=NumberRange.new(.14,.32);sparks.Drag=3
 sparks.Acceleration=Vector3.new(0,-34,0);sparks.Parent=spot
 rig.spot=spot;rig.sparks=sparks
 local trail=fxPart(self.fx,'LancerMotes',SHOT.WHITE);trail.Transparency=1;trail.Size=Vector3.one*.2
 local motes=Instance.new('ParticleEmitter');motes.Name='Motes'
 EnergyDisc.configure(motes,.13,.2,1,0,.3)
 motes.LightEmission=.5;motes.LightInfluence=0;motes.Brightness=1;motes.Enabled=false;motes.Rate=0
 motes.Shape=Enum.ParticleEmitterShape.Box;motes.ShapeStyle=Enum.ParticleEmitterShapeStyle.Volume
 motes.SpreadAngle=Vector2.new(180,180);motes.Speed=NumberRange.new(.2,.9);motes.Drag=1.2
 motes.Lifetime=NumberRange.new(1,1.6);motes.Acceleration=Vector3.new(0,.7,0);motes.Parent=trail
 rig.trail=trail;rig.motes=motes
 return rig
end
function V:pulseShot(from: Vector3,to: Vector3,primary: Color3,accent: Color3?,owned: boolean?)
 if not self.cube or self:reduced() or (from-to).Magnitude<.5 then return end
 local now=os.clock()
 local rig
 for _,r in ipairs(self.shots) do if now-r.at>=SHOT.BUSY then rig=r;break end end
 if not rig then
  if #self.shots<SHOT.MAX then rig=self:shotRig();table.insert(self.shots,rig)
  else
   -- All six busy: the oldest one fires again.
   rig=self.shots[1]
   for _,r in ipairs(self.shots) do if r.at<rig.at then rig=r end end
  end
 end
 local edge=accent or primary
 -- Each lance punch lands with a small jolt when it goes fat.
 if owned and self.ctx.beat then
  table.insert(self.pending,{at=now+SHOT.FAT,run=function() self.ctx.beat('Hit',to,workspace:GetServerTimeNow(),1) end})
 end
 rig.at=now;rig.from=from;rig.to=to;rig.owned=owned==true;rig.idle=false;rig.landed=false;rig.lingered=false
 rig.mid.Color=ColorSequence.new(primary)
 for _,side in ipairs(rig.frame) do side.Color=primary end
 rig.sparks.Color=ColorSequence.new(SHOT.GOLD,primary)
 rig.motes.Color=ColorSequence.new(primary:Lerp(SHOT.WHITE,.45),edge)
 rig.primary=primary
 self:stepShot(rig,now)
end
function V:stepShot(rig: any,now: number)
 local t=now-rig.at
 if t>=SHOT.BUSY then
  -- Done: everything hidden until the rig fires again (the motes, already
  -- emitted in world space, keep drifting).
  rig.idle=true
  rig.core.Enabled=false;rig.mid.Enabled=false;rig.red.Enabled=false;rig.cyan.Enabled=false
  for _,side in ipairs(rig.frame) do side.Transparency=1 end
  rig.crater.Transparency=1
  return
 end
 local from,to=rig.from,rig.to
 local ground=to+Vector3.yAxis*.06
 local on=t<SHOT.LIFE
 if rig.core.Enabled~=on then rig.core.Enabled=on;rig.mid.Enabled=on;rig.red.Enabled=on;rig.cyan.Enabled=on end
 if on then
  -- Needle, stretch, hold (shaking), squash, out.
  local width,reach=SHOT.HAIR*2,1
  if t<SHOT.NEEDLE then reach=t/SHOT.NEEDLE
  elseif t<SHOT.FAT then local u=(t-SHOT.NEEDLE)/(SHOT.FAT-SHOT.NEEDLE);width=width+(SHOT.WIDTH-width)*(1-(1-u)^2)
  elseif t<SHOT.HOLD then width=SHOT.WIDTH
  elseif t<SHOT.SQUASH then local u=(t-SHOT.HOLD)/(SHOT.SQUASH-SHOT.HOLD);width=SHOT.HAIR+(SHOT.WIDTH-SHOT.HAIR)*(1-u*u)
  else width=SHOT.HAIR end
  local fade=math.clamp((t-SHOT.SQUASH)/(SHOT.LIFE-SHOT.SQUASH),0,1)
  local dir=(to-from).Unit
  local camera=workspace.CurrentCamera
  local look=camera and camera.CFrame.LookVector or Vector3.zAxis
  local side=dir:Cross(look)
  side=side.Magnitude>.05 and side.Unit or Vector3.xAxis
  local shake=Vector3.zero
  if t>=SHOT.FAT and t<SHOT.HOLD then shake=side*self.random:NextNumber(-SHOT.SHAKE,SHOT.SHAKE) end
  local top=from+shake
  local bottom=from:Lerp(to,reach)+shake*.5
  rig.top.WorldPosition=top;rig.bottom.WorldPosition=bottom
  local fringe=side*SHOT.FRINGE*math.clamp(width/SHOT.WIDTH,0,1)
  rig.redTop.WorldPosition=top+fringe;rig.redBottom.WorldPosition=bottom+fringe
  rig.cyanTop.WorldPosition=top-fringe;rig.cyanBottom.WorldPosition=bottom-fringe
  rig.core.Width0=width*.55;rig.core.Width1=width*.55
  rig.mid.Width0=width;rig.mid.Width1=width
  rig.red.Width0=width*.85;rig.red.Width1=width*.85
  rig.cyan.Width0=width*.85;rig.cyan.Width1=width*.85
  if fade~=rig.fade then
   rig.fade=fade
   rig.core.Transparency=NumberSequence.new(.05+.95*fade)
   rig.mid.Transparency=NumberSequence.new(.4+.6*fade)
   rig.red.Transparency=NumberSequence.new(.62+.38*fade)
   rig.cyan.Transparency=NumberSequence.new(.62+.38*fade)
  end
 end
 if t>=SHOT.NEEDLE and not rig.landed then
  -- The needle lands: sparks, and a short dim light for your own.
  rig.landed=true
  rig.spot.CFrame=CFrame.new(ground)
  rig.sparks:Emit(10)
  if rig.owned then self:lightFlash(ground+Vector3.yAxis*.6,rig.primary,9,3.5,.22) end
 end
 if rig.landed then
  -- The square shock frame grows from 1 to 6 studs and fades over .4 s.
  local u=math.clamp((t-SHOT.NEEDLE)/.4,0,1)
  local size=1+5*(1-(1-u)^2)
  local thick=.1*(1-u)+.04
  for i,part in ipairs(rig.frame) do
   if u>=1 then part.Transparency=1
   else
    part.Transparency=.3+.7*u
    part.Size=Vector3.new(size+thick,.03,thick)
    part.CFrame=CFrame.new(ground)*CFrame.Angles(0,math.pi/4+(i-1)*math.pi/2,0)*CFrame.new(0,0,size*.5)
   end
  end
  -- The small dark crater fades over .6 s.
  local c=math.clamp((t-SHOT.NEEDLE)/.6,0,1)
  rig.crater.Transparency=.25+.75*c^1.5
  rig.crater.Size=Vector3.new(.04,1.2+.5*(1-(1-c)^3),1.2+.5*(1-(1-c)^3))
  rig.crater.CFrame=CFrame.new(to+Vector3.yAxis*.03)*CFrame.Angles(0,0,math.pi/2)
 end
 if t>=SHOT.HOLD and not rig.lingered then
  -- Motes along the path, as the beam starts to squash; they drift on.
  rig.lingered=true
  local length=(to-from).Magnitude
  rig.trail.Size=Vector3.new(.18,.18,math.max(.2,length))
  rig.trail.CFrame=CFrame.lookAt(from:Lerp(to,.5),to)
  rig.motes:Emit(math.clamp(math.floor(length*2),6,16))
 end
end
function V:stepShots(now: number)
 for _,rig in ipairs(self.shots) do
  if not rig.idle then self:stepShot(rig,now) end
 end
 if StrikeArt then
  for _,rig in ipairs(self.slashes) do if not rig.idle then StrikeArt.stepSlash(rig,now) end end
  for _,rig in ipairs(self.bolts) do if not rig.idle then StrikeArt.stepBolt(rig,now) end end
 end
end
-- A free rig from a pool (at most `max`; when all are busy the oldest
-- fires again).
local function pooled(list: {any},max: number,make: () -> any): any
 for _,r in ipairs(list) do if r.idle then return r end end
 if #list<max then local r=make();table.insert(list,r);return r end
 local oldest=list[1]
 for _,r in ipairs(list) do if r.at<oldest.at then oldest=r end end
 return oldest
end
-- The Crescent's slash (owner reference): a painted crescent sheet turning
-- through a tilted plane at the hit, its seam glowing on the rock.
function V:slashShot(hit: Vector3,dir: Vector3?,owned: boolean?,quiet: boolean?)
 if not StrikeArt or not self.cube or self:reduced() then return end
 StrikeArt.prepare()
 local rig=pooled(self.slashes,5,function() return StrikeArt.newSlash(self.fx) end)
 local d=dir or Vector3.new(math.cos(os.clock()*3),0,math.sin(os.clock()*3))
 local tilt=math.rad(14+self.random:NextNumber(0,18))*(self.random:NextNumber()<.5 and -1 or 1)
 StrikeArt.fireSlash(rig,hit,d,tilt,7.2,os.clock(),owned)
 if self.ctx.audio and not quiet then
  self.ctx.audio:play('tool_slice',hit,{pitch=1.12+self.random:NextNumber(-.05,.05),level=owned and 1 or .55})
  self.ctx.audio:play('crystal_snap',hit,{pitch=1.45,level=owned and .45 or .25})
 end
 if owned and self.ctx.beat then self.ctx.beat('Hit',hit,workspace:GetServerTimeNow(),.8) end
end
-- The Stormcaller's living lightning from the drone to its bite.
function V:boltShot(from: Vector3,to: Vector3,owned: boolean?,scale: number?,quiet: boolean?)
 if not StrikeArt or not self.cube or self:reduced() or (from-to).Magnitude<.5 then return end
 StrikeArt.prepare()
 local rig=pooled(self.bolts,4,function() return StrikeArt.newBolt(self.fx) end)
 StrikeArt.fireBolt(rig,from,to,os.clock(),owned,scale)
 if self.ctx.audio and (scale or 1)>.6 and not quiet then
  self.ctx.audio:play('coil_fire',from,{pitch=1.25,level=owned and .8 or .45})
  self.ctx.audio:play('crystal_electric',to,{pitch=1.05+self.random:NextNumber(-.06,.06),level=owned and 1 or .5})
 end
 if owned and (scale or 1)>.6 and self.ctx.beat then self.ctx.beat('Hit',to,workspace:GetServerTimeNow(),.9) end
end

-- Rock to collect: the server leaves a (hidden) Dust part where a piece
-- broke and credits its owner when they are close. One pebble of that
-- piece's rubble marks it and flies to the owner when it is credited.
function V:addDust(part: Instance,live: boolean)
 if not part:IsA('BasePart') or self.dust[part] then return end
 local count=part:GetAttribute('Count') or 1
 local now=os.clock()
 local entry={part=part,owner=part:GetAttribute('Owner'),units=count,initial=count,frags={},born=live and now or now-10,flown=0,at=part.Position,
  total=part:GetAttribute('Units0') or count,frac=tonumber(part:GetAttribute('TookFrac')) or 0,bornAt=tonumber(part:GetAttribute('Born')),life=tonumber(part:GetAttribute('Life'))}
 -- (Meteor rock's rubble: its meteor's colour, Server scene.meteorAt.)
 local mc=part:GetAttribute('MeteorColor')
 if typeof(mc)=='Color3' then entry.meteor=mc end
 -- (cut short by the server when you have too many lying: DigCube.RUBBLE_PILES)
 part:GetAttributeChangedSignal('Life'):Connect(function() entry.life=tonumber(part:GetAttribute('Life')) or entry.life end)
 if live then
  for _,f in ipairs(self.frags) do
   -- (Up to 2 s back: the dust part can arrive well after the break's
   -- pieces, and an unclaimed piece sinks away; owner, Nov 24: "large
   -- chunks of gravel randomly disappear".)
   -- (Dec 8: 3.5 s and 20 studs, was 2 and 14: fewer stray pieces.)
   if not f.dust and not f.vanishing and now-f.born<3.5 and Vector3.new(f.pos.X-entry.at.X,0,f.pos.Z-entry.at.Z).Magnitude<20 then
    self:claim(entry,f)
   end
  end
 end
 -- Pieces set aside when this chunk's view last went (keepRubble): back
 -- as they were, the same pile.
 -- (Streamed-in dust parts arrive as new instances through ChildAdded,
 -- so this is looked up for live parts too, by the pile's own key.)
 local field=self.ctx.field
 local key=field and field.keep and V.pileKey(part)
 local kept=key and field.keep[key]
 V.dbg(live and 'DbgDustLive' or 'DbgDustSeen')
 if kept then
  V.dbg('DbgPilesBack');V.dbg('DbgPiecesBack',#kept.frags)
  field.keep[key]=nil;entry.born=kept.born
  for _,f in ipairs(kept.frags) do
   for _,q in ipairs(f.parts) do q.part.Parent=self.fx end
   f.parked=nil;f.dust=nil;f.keeper=nil;f.restSeen=nil;f.restCheck=0;f.restTo=nil;f.restOff=nil;f.restStep=nil
   self:claim(entry,f);table.insert(self.frags,f)
  end
 end
 self.dust[part]=entry
 -- A Nebula's or Comet's held rock came down here (Server scene.meteorFall):
 -- the chunks MeteorView drew falling become this pile's pieces.
 local hook=field and field.meteorPile
 if hook and part:GetAttribute('MeteorId') then
  local ok,err=pcall(hook,self,part,entry)
  if not ok then warn('[Meteors] pile: '..tostring(err)) end
 end
 table.insert(self.connections,part:GetAttributeChangedSignal('Count'):Connect(function()
  entry.units=part:GetAttribute('Count') or 0
 end))
end

-- Pickup feel (owner, Nov 23: "make it WAY more satisfying"). Client-only;
-- the server still decides what is collected. Rubble is only picked up by
-- the vacuum (owner, Nov 24: "remove the passive rock sucking"):
--  * near the cone: your own pieces quiver and lean toward the mouth; one
--    the cone has caught rattles hard for a moment, then rips free
--  * collected: each piece is sucked into the vacuum (stepPull)
--  * arrival: a tick that climbs in pitch piece after piece (a run of piles
--    keeps climbing), a puff of sparkles in the rock's color, and a deeper
--    chime and a bigger puff when the last piece of a pile goes in
function V:rubbleTarget(ownerId: number?): Vector3?
 local player=ownerId and Players:GetPlayerByUserId(ownerId)
 local character=player and player.Character
 if not character then return nil end
 local torso=character:FindFirstChild('UpperTorso') or character:FindFirstChild('Torso')
 if torso and torso:IsA('BasePart') then return torso.CFrame:PointToWorldSpace(Vector3.new(0,.3,.8)) end
 local root=character:FindFirstChild('HumanoidRootPart')
 return root and root:IsA('BasePart') and root.Position or nil
end
function V:rubbleEager(f: any,now: number): Vector3?
 local entry=f.dust
 if not entry or entry.owner~=self.meId or self:reduced() then return nil end
 if not f.seed then f.seed=self.random:NextNumber(0,math.pi*2) end
 -- About to be ripped up: a hard rattle in place.
 if f.pull and now<f.pull then
  -- Caught: it rattles harder and harder and leans toward the mouth.
  local r=self.random
  local u=math.clamp((now-(f.pullFrom or now))/math.max(.05,f.pull-(f.pullFrom or now)),0,1)
  local vac=self.ctx.field and self.ctx.field.vac
  local lean=Vector3.zero
  if vac and vac.mouth then
   local d=vac.mouth-f.base.Position
   d=Vector3.new(d.X,0,d.Z)
   if d.Magnitude>1e-3 then lean=d.Unit*.2*u*u end
  end
  local a=.03+.07*u
  return lean+Vector3.new(r:NextNumber(-a,a),r:NextNumber(0,a*1.6),r:NextNumber(-a,a))
 end
 -- Near the vacuum's cone: it quivers and leans toward the mouth.
 local vac=self.ctx.field and self.ctx.field.vac
 local w=vac and vac.on and vac.mouth and vac:near(f.base.Position) or 0
 if w<=0 then return nil end
 local to=vac.mouth-f.base.Position
 local dir=to.Magnitude>1e-3 and to.Unit or Vector3.zero
 return dir*w*.4+Vector3.yAxis*w*.14*(1+math.sin(now*34+f.seed))
end
function V:rubbleSpark(at: Vector3,color: Color3,count: number)
 if self:reduced() then return end
 local spark=self.rubbleSparks
 if not spark or not spark.part.Parent then
  local part=fxPart(self.fx,'RubbleSpark',Color3.new(1,1,1))
  part.Transparency=1;part.Size=Vector3.one*.2;part.CastShadow=false
  local emitter=Instance.new('ParticleEmitter')
  emitter.Texture='rbxasset://textures/particles/sparkles_main.dds'
  emitter.Rate=0;emitter.Lifetime=NumberRange.new(.22,.42);emitter.Speed=NumberRange.new(5,10)
  emitter.SpreadAngle=Vector2.new(180,180);emitter.Drag=7;emitter.LightEmission=.5
  -- (Owner, Nov 25: "the large particles from the vacuum are very
  -- distracting": half the size, and far fewer, below.)
  emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.22),NumberSequenceKeypoint.new(1,0)})
  emitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.3),NumberSequenceKeypoint.new(1,.9)})
  emitter.Parent=part
  spark={part=part,emitter=emitter};self.rubbleSparks=spark
 end
 spark.part.CFrame=CFrame.new(at)
 spark.emitter.Color=ColorSequence.new(color:Lerp(Color3.new(1,1,1),.45))
 spark.emitter:Emit(count)
end
function V:rubbleArrive(f: any,target: Vector3,now: number)
 local entry=f.dust
 local mine=entry~=nil and entry.owner==self.meId
 local first=f.parts[1] and f.parts[1].part
 local color=first and first.Color or SHARD_DARK
 local last,big=false,false
 if entry then
  entry.arrived=(entry.arrived or 0)+1;entry.arriveAt=os.clock()
  -- Your piece is in the bag: one unit of its pile's rock, every piece
  -- (owner, Nov 26: "you suck up rocks, and the ui reacts, but nothing in
  -- the numbers changes ... just let them get money"; a pile used to hold
  -- 1-3 units for all its pieces). V.BAG, sent by Field:stepShares. The
  -- pile itself still goes down by an equal part of what is left, so the
  -- last piece left finishes it (for every client and the vacuum drone).
  if mine and not f.inBag then
   f.inBag=true
   V.BAG.mine=(V.BAG.mine or 0)+1
   V.BAG.pieces+=1;V.BAG.changed=true
   local from=math.max(entry.frac or 0,tonumber(entry.part:GetAttribute('TookFrac')) or 0)
   if from<1 then
    local left=1
    for _,g in ipairs(entry.frags) do if g~=f and not g.dead and not g.inBag and not g.vanishing then left+=1 end end
    entry.frac=left<=1 and 1 or from+(1-from)/left
    entry.sendUntil=os.clock()+20
   end
  end
  big=#entry.frags>=5
  last=(entry.part:GetAttribute('CollectedAt') or 0)>0
  for _,g in ipairs(entry.frags) do if g~=f and not g.dead then last=false;break end end
 end
 if last then self:rubbleSpark(target,color,big and 5 or 3) end
 -- (Meteor rubble: a spark of its meteor's colour with every piece in.)
 if entry and entry.meteor and not self:reduced() then self:rubbleSpark(target,entry.meteor,last and 4 or 1) end
 if not mine or not self.ctx.audio then return end
 local chain=self.gulp
 if not chain or now-chain.at>.8 then chain={n=0,at=now};self.gulp=chain end
 chain.n+=1;chain.at=now
 local climb=math.min(chain.n,25)
 -- Layered: the climbing tick with a little random pitch (so a fast run
 -- never sounds like one sample repeating), and on the pile's last piece a
 -- deeper chime with a bright credit ding over it.
 -- Each piece: a stone knock (climbing a little through a run) with a
 -- gravel clink under it; the pile's last piece knocks lower and fuller.
 -- (In a fast stream every piece still clicks in, but the knock and the
 -- clink are spaced so it rattles instead of machine-gunning.)
 if now>=(self.knockAt or 0) then
  self.knockAt=now+.07
  self.ctx.audio:play('rubble_in',target,{pitch=(.95+.015*climb)*self.random:NextNumber(.95,1.05),level=.9})
 end
 if now>=(self.clinkAt or 0) then
  self.clinkAt=now+.11
  self.ctx.audio:play('gravel_clink',target,{pitch=self.random:NextNumber(.95,1.15),level=.7})
 end
 if last then
  self.ctx.audio:play('rubble_in',target,{pitch=.8,level=big and 1.4 or 1.1})
 end
end

-- The rock vacuum (DigVacuum): your own pieces in its fan are taken, nearest
-- first, and their piles are asked for (CollectRubble).
-- Owner, Nov 24: "its behavior needs to be reworked quite a bit as it is
-- NOT fun to use currently", and it should "not randomly pause". It used to
-- take one piece every .07 s, only from a cone that tipped with the camera,
-- and a piece whose pile the server had not credited yet waited at the lip.
-- Now every piece in the fan is taken, several at once (more, and faster,
-- as the vacuum works up to power: vac:grabGap, vac:flyMax), and a piece
-- goes in when it gets there while its pile keeps being asked for (every
-- VAC_RETRY, until it is paid). A full backpack takes nothing (vac:choke).
local VAC_RETRY=.35 -- seconds before the same pile is asked for again while vacuuming
local PAID_KEEP=300 -- seconds a paid pile's untaken pieces lie before they crumble
function V:vacuumDust(vac: any,now: number)
 local ask={}
 local send=now>=(self.touchAt or 0)
 local list={}
 local flying=0
 for part,entry in pairs(self.dust) do
  if entry.owner==self.meId and (part.Parent or entry.paid) and not entry.goneAt and not (part.Parent and part:GetAttribute('HelperVac')) then
   for _,f in ipairs(entry.frags) do
    if f.pull and not f.dead then flying+=1
    elseif not f.dead and not f.parked and not f.flyAt and not f.hoseAt and stays(f) and f.pos and now>=(f.vacAfter or 0) and vac:inCone(f.pos) then
     if not f.settled and f.loose and f.released then self:settle(f) end
     if f.settled and f.base then
      entry.pulling=true
      table.insert(list,{f=f,d=(f.pos-vac.mouth).Magnitude})
     end
    end
   end
   -- A pile it has touched is asked for until it is paid, even after its
   -- pieces have gone in (they never wait at the lip).
   -- (Credit is per piece as it arrives: rubbleArrive, Field:stepShares.)
  end
 end
 if #list>0 and vac.full then vac:choke(now);list={} end
 if #list>0 then
  table.sort(list,function(a,b) return a.d<b.d end)
  if (vac.grabAt or 0)<now-.1 then vac.grabAt=now end
  local n=0
  while n<#list and now>=vac.grabAt and flying<vac:flyMax() do
   n+=1
   local f=list[n].f
   vac.grabAt+=vac:grabGap()*math.sqrt(self:pullMass(f))
   self:startPull(f,now+self:pullRattle(f))
   flying+=1
  end
 end
 if #ask>0 and self.ctx.command then
  self.touchAt=now+.15
  pcall(function() self.ctx.command:FireServer('CollectRubble',ask) end)
 end
end
-- How heavy a piece feels (about .6 for a chip to 2.5 for a big chunk).
function V:pullMass(f: any): number
 if not f.pmass then
  local size=f.parts[1] and f.parts[1].size or Vector3.one
  f.pmass=math.clamp(size.Magnitude*(f.scale or f.k or 1)/1.4,.6,2.5)
 end
 return f.pmass
end
function V:pullRattle(f: any): number return .04+.035*self:pullMass(f) end
-- A short streak of light behind a piece in flight (so it reads from the
-- third-person camera); removed when it lands or is let go.
-- A piece in flight is also lit up (pale and bright), so it stands out
-- from the grey rock it came off.
local PULL_LIT=Color3.fromRGB(236,255,250)
function V:pullTrail(f: any,on: boolean)
 if not on then
  if f.ptrail then for _,x in ipairs(f.ptrail) do x:Destroy() end;f.ptrail=nil end
  if f.plit then
   for _,q in ipairs(f.parts) do if q.litFrom then q.part.Color=q.litFrom;q.litFrom=nil end end
   f.plit=nil
  end
  return
 end
 if f.ptrail or self:reduced() then return end
 local part=f.parts[1] and f.parts[1].part
 if not part then return end
 f.plit=true
 for _,q in ipairs(f.parts) do q.litFrom=q.part.Color;q.part.Color=q.part.Color:Lerp(PULL_LIT,.15) end -- (owner: "dont change the color of rocks that much")
 local a0=Instance.new('Attachment');a0.Position=Vector3.new(0,.22,0);a0.Parent=part
 local a1=Instance.new('Attachment');a1.Position=Vector3.new(0,-.22,0);a1.Parent=part
 local trail=Instance.new('Trail');trail.Attachment0=a0;trail.Attachment1=a1;trail.Lifetime=.2;trail.LightEmission=.8;trail.FaceCamera=true
 trail.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(120,226,214))
 trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.25),NumberSequenceKeypoint.new(1,1)})
 trail.WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,.2)})
 trail.Parent=part
 f.ptrail={trail,a0,a1}
end
function V:startPull(f: any,at: number)
 f.pull=at;f.pullFrom=at-self:pullRattle(f)
 f.ppos=f.base.Position;f.prot=f.base.Rotation
 f.pk=f.scale or f.k
 f.pvel=nil;f.pstep=nil;f.proll=nil;f.pt0=nil
 self:pullMass(f)
end
-- Let go (vacuum off, or aimed away before the pile was credited): it drops
-- back onto the rock where it is.
function V:dropPull(f: any): (string,CFrame,number)
 self:pullTrail(f,false)
 -- (Live rubble: it falls from here with the speed it had: restOnRock.)
 f.wakeV=f.pvel;f.wakeAt=nil
 f.pull=nil;f.pvel=nil
 f.base=CFrame.new(f.ppos)*(f.proll or CFrame.identity)*f.prot
 f.restTo=nil;f.restSeen=nil;f.restCheck=0;f.restOff=.4;f.fallV=0;f.settled=true
 return 'drop',f.base,f.pk or f.k
end
-- The pull (owner, Nov 24: "no weight, no anticipation"; "make pieces
-- shrink a little and spin less. it looks really erratic"; then "NOT fun to
-- use ... much more FUN and impact"). Each piece:
--  * rattles and leans toward you for a moment (rubbleEager), then
--  * pops loose (a hop, a puff of grit, a clink) and skids along the ground
--    toward you, bouncing and rolling, faster and faster
--  * within LIFT studs it is flung up into the mouth, always aimed at where
--    the mouth is now, so walking or turning never strands it; it shrinks
--    only in the last few studs
--  * goes in on arrival with the gulp (rubbleArrive, vac:gulp); the last
--    piece of a pile, or a heavy one, lands with the big thunk
local LIFT=5.5 -- studs (flat) from the mouth where a piece leaves the ground
local PULL_GRAVITY=-60
function V:stepPull(f: any,now: number): (string,CFrame?,number?)
 local vac=self.ctx.field and self.ctx.field.vac
 local entry=f.dust
 -- (Owner, Nov 24: "does not drop rocks when it is turned off". Put away,
 -- everything it was pulling drops where it is and falls to the rock; the
 -- vacuum picks it up again later.)
 local mouth=vac and vac.on and vac.mouth
 local aim=vac and vac.aim
 if not mouth or not aim then return self:dropPull(f) end
 local mass=self:pullMass(f)
 local k=f.pk or f.k
 local power=vac.power or .6
 local dt=math.clamp(now-(f.pstep or now),0,1/20);f.pstep=now
 if not f.pvel then
  -- Pops loose: a hop up and toward the mouth, a puff of grit and a click.
  local to=mouth-f.ppos
  local flat=Vector3.new(to.X,0,to.Z)
  flat=flat.Magnitude>1e-3 and flat.Unit or Vector3.zero
  f.pvel=flat*(3+4*power)+Vector3.yAxis*(4+3*power-1.2*mass+self.random:NextNumber(0,2))
  f.pfloor=f.ppos.Y;f.pt0=now;f.proll=CFrame.identity
  self:slump(f,now)
  self:pullTrail(f,true)
  if self.ctx.audio and now>=(self.ripAt or 0) then
   self.ripAt=now+.06
   self.ctx.audio:play('gravel_clink',f.ppos,{level=.5+.15*mass,pitch=(1.15-.1*mass)*self.random:NextNumber(.95,1.05)})
  end
 end
 local into=mouth-aim*.15
 local to=into-f.ppos
 local d=to.Magnitude
 local flatD=Vector3.new(to.X,0,to.Z).Magnitude
 if flatD>DigVacuum.RANGE+8 then return self:dropPull(f) end
 if d<.8 or now-f.pt0>2.5 then
  local last=entry~=nil and #entry.frags>=3
  if last then for _,g in ipairs(entry.frags) do if g~=f and not g.dead then last=false;break end end end
  self:pullTrail(f,false)
  self:rubbleArrive(f,mouth,now)
  local part=f.parts[1] and f.parts[1].part
  vac:gulp(part and part.Color,last or mass>1.8)
  return 'gone',nil,nil
 end
 -- Along the ground until LIFT studs out, then up into the mouth.
 local lift=math.clamp(1-(flatD-1.2)/LIFT,0,1)
 local goal=Vector3.new(into.X,f.pfloor+(into.Y-f.pfloor)*lift*lift,into.Z)
 local near=1-math.clamp(flatD/(DigVacuum.RANGE+2),0,1)
 local speed=(10+40*near*near)*(.5+.5*power)/mass^.3
 local dir=goal-f.ppos
 dir=dir.Magnitude>1e-3 and dir.Unit or Vector3.zero
 local steer=5+16*lift
 local v=f.pvel+(dir*speed-f.pvel)*math.min(1,dt*steer)
 if lift<.35 then v+=Vector3.yAxis*PULL_GRAVITY*dt*(1-lift/.35) end
 local pos=f.ppos+v*dt
 -- Skidding: it bounces off the floor it lay on.
 if lift<.35 and pos.Y<f.pfloor then
  pos=Vector3.new(pos.X,f.pfloor,pos.Z)
  if v.Y<0 then v=Vector3.new(v.X,-v.Y*.3,v.Z) end
 end
 f.pvel=v;f.ppos=pos
 -- It rolls as it skids (less as it is lifted).
 local flatV=Vector3.new(v.X,0,v.Z)
 if flatV.Magnitude>.1 then
  local axis=Vector3.yAxis:Cross(flatV.Unit)
  f.proll=CFrame.fromAxisAngle(axis,flatV.Magnitude*dt*(1-lift)*.9/math.max(.4,mass))*f.proll
 end
 local shrink=math.clamp(d/3.5,0,1)
 return 'pull',CFrame.new(pos)*f.proll*f.prot,k*(.45+.55*shrink)
end

-- The resting-piece count (self.resting); thins the oldest piles past
-- RESTING_MAX to one piece each (their rock is still all there). Walking
-- into rubble no longer collects it (owner, Nov 24): only the vacuum does.
-- A piece set aside by the cap below: out of the world, kept whole.
function V:unpark(f: any)
 if not f.parked then return end
 f.parked=nil
 for _,q in ipairs(f.parts) do q.part.Parent=self.fx end
end
function V:countResting(now: number)
 if now>=(self.restCountAt or 0) then
  self.restCountAt=now+.25
  local count,piles=0,{}
  local me=self.mePos
  for _,entry in pairs(self.dust) do
   -- Back near a pile: the pieces the cap set aside come back.
   local near=me and Vector3.new(entry.at.X-me.X,0,entry.at.Z-me.Z).Magnitude<THIN_NEAR
   local n=0
   for _,f in ipairs(entry.frags) do
    if near and f.parked then self:unpark(f) end
    if not f.dead and not f.parked and not f.flyAt and not f.pull and stays(f) then n+=1 end
   end
   count+=n
   if n>1 then table.insert(piles,entry) end
  end
  if count>RESTING_MAX then
   table.sort(piles,function(a,b) return a.born<b.born end)
   local me=self.mePos
   for _,entry in ipairs(piles) do
    if count<=RESTING_MAX then break end
    if me and Vector3.new(entry.at.X-me.X,0,entry.at.Z-me.Z).Magnitude<THIN_NEAR then continue end
    local kept=false
    for _,f in ipairs(entry.frags) do
     if not f.dead and not f.parked and not f.flyAt and not f.pull and stays(f) and (f.settled or not f.loose) then
      if not kept then kept=true
      else
       -- (Owner, Nov 25: "debris shrinks into tiny weird piles if you
       -- leave and come back": these pieces used to fade for good.) Set
       -- aside whole while you are away; back when you come near.
       if not f.settled then self:settle(f) end
       f.parked=true;for _,q in ipairs(f.parts) do q.part.Parent=nil end;count-=1;V.dbg('DbgParked')
      end
     end
    end
   end
  end
  self.resting=count
 end
end
-- Wading through rubble (owner, Nov 24: "make wading through the gravel
-- chunks have a gravel sound ... and also slow the player down further"):
-- resting pieces (anyone's) round your feet crunch with a gravel step as you
-- walk, and slow you by up to WADE_SLOW studs/s (eased in and out, taken
-- off on top of anything else and given back exactly).
local WADE_REACH=2.8 -- studs (flat) from your feet that count as wading
local WADE_SLOW=4
-- Each chunk of the field has its own view and each slows you for its own
-- pieces, so where chunks meet the slows stacked (with the vacuum's own, to
-- a standstill, and past zero the give-back was no longer exact). Wading
-- never takes you under WADE_FLOOR studs/s, and gives back what it took.
local WADE_FLOOR=6
function V:stepWade(root: BasePart?,now: number)
 local dt=math.clamp(now-(self.wadeStep or now),0,.1);self.wadeStep=now
 local n=0
 if root then
  local feet=root.Position-Vector3.yAxis*3
  local v=root.AssemblyLinearVelocity
  local flatV=Vector3.new(v.X,0,v.Z)
  local speed=flatV.Magnitude
  -- Live rubble: you shoulder pieces aside as you walk (KICK_*), and
  -- landing in the pile from a jump throws them out (STOMP_*).
  local landed=V.LIVE_RUBBLE and (self.wadeVy or 0)< -STOMP_SPEED and v.Y> -3
  local fell=landed and -(self.wadeVy or 0) or 0
  self.wadeVy=v.Y
  local kicking=V.LIVE_RUBBLE and (landed or (speed>=KICK_SPEED and now>=(self.kickAt or 0)))
  local reach=landed and STOMP_REACH or KICK_REACH
  local hit={}
  for _,f in ipairs(self.frags) do
   if f.settled and f.base and not f.dead and not f.parked and not f.pull and not f.flyAt and stays(f) then
    local d=f.base.Position-feet
    local flat2=d.X*d.X+d.Z*d.Z
    if math.abs(d.Y)<2.5 and flat2<WADE_REACH*WADE_REACH then n=math.min(6,n+1) end
    if kicking and math.abs(d.Y)<3.2 and flat2<reach*reach and now>=(f.wakeAt or 0) then table.insert(hit,{f=f,d=d,flat=math.sqrt(flat2)}) end
   end
  end
  if #hit>0 then
   table.sort(hit,function(a,b) return a.flat<b.flat end)
   local r=self.random
   local heading=speed>.1 and flatV/speed or Vector3.zero
   local thrown=0
   for _,e in ipairs(hit) do
    local f=e.f
    local away=e.flat>.05 and Vector3.new(e.d.X,0,e.d.Z)/e.flat or heading
    local mass=self:pullMass(f)
    local vel,spin
    if landed then
     -- Out from where you came down, harder the nearer and the further you fell.
     local force=math.clamp(fell/40,.5,1.4)*(1-.6*e.flat/STOMP_REACH)
     vel=(away*r:NextNumber(7,12)+Vector3.yAxis*r:NextNumber(10,16))*force/mass^.7
     spin=Vector3.yAxis:Cross(away)*r:NextNumber(3,7)/mass+r:NextUnitVector()*1.5
    else
     -- Mostly the way you are going, a little aside; a boulder only rocks.
     local push=heading*.8+away*.55
     push=push.Magnitude>.05 and push.Unit or away
     vel=push*speed*r:NextNumber(.45,.8)/mass+Vector3.yAxis*r:NextNumber(3,6.5)/mass
     spin=Vector3.yAxis:Cross(push)*r:NextNumber(2,6)/mass+r:NextUnitVector()*1.2
    end
    if self:wake(f,now,vel,spin,landed and 'woke-stomp' or 'woke-kick') then
     thrown+=1
     if not landed then
      self.kickAt=now+KICK_GAP
      if self.ctx.audio then self.ctx.audio:play('gravel_clink',f.base.Position,{level=.45+.2*mass,pitch=(1.2-.15*mass)*r:NextNumber(.92,1.08)}) end
      break
     end
     if thrown>=12 then break end
    end
   end
   if landed and thrown>0 then
    local first=hit[1].f.parts[1]
    self:puff(feet+Vector3.yAxis*.4,first and first.part.Color or SHARD_DARK,1.1,0)
    if self.ctx.audio then
     self.ctx.audio:play('stone_land',feet,{level=math.clamp(.6+fell/60,.6,1.3),pitch=r:NextNumber(.8,.95)})
     self.ctx.audio:play('gravel_step',feet,{level=1,pitch=r:NextNumber(.8,.95)})
    end
   end
  end
 end
 local character=root and root.Parent
 local humanoid=character and character:FindFirstChildOfClass('Humanoid')
 -- Slow, eased so it never snaps.
 local want=math.min(WADE_SLOW,n*1.1)
 self.wadeWant=(self.wadeWant or 0)+(want-(self.wadeWant or 0))*math.min(1,dt*6)
 if self.wadeHumanoid and self.wadeHumanoid~=humanoid then self.wadeSlow=nil;self.wadeHumanoid=nil end
 local have=self.wadeSlow or 0
 local next_=math.floor(self.wadeWant*10+.5)/10
 if humanoid then next_=math.max(0,math.min(next_,humanoid.WalkSpeed+have-WADE_FLOOR)) end
 if humanoid and next_~=have then
  humanoid.WalkSpeed=humanoid.WalkSpeed-next_+have
  self.wadeSlow=next_>0 and next_ or nil;self.wadeHumanoid=next_>0 and humanoid or nil
 end
 -- Crunch: one gravel step per stride while you move through it.
 if n>0 and root and self.ctx.audio then
  local v=root.AssemblyLinearVelocity
  local speed=Vector3.new(v.X,0,v.Z).Magnitude
  if speed>2.5 and now>=(self.wadeSoundAt or 0) then
   self.wadeSoundAt=now+math.clamp(3.4/speed,.22,.5)
   self.ctx.audio:play('gravel_step',root.Position-Vector3.yAxis*3,{level=.55+.09*n,pitch=self.random:NextNumber(.9,1.1)})
   self.ctx.audio:play('gravel_clink',root.Position-Vector3.yAxis*3,{level=.4+.08*n,pitch=self.random:NextNumber(.9,1.1)})
  end
 end
end
function V:endWade()
 local humanoid=self.wadeHumanoid
 if humanoid and self.wadeSlow and humanoid.Parent then humanoid.WalkSpeed=humanoid.WalkSpeed+self.wadeSlow end
 self.wadeSlow=nil;self.wadeHumanoid=nil;self.wadeWant=0
end
function V:stepDust(now: number)
 local me=Players.LocalPlayer
 local root=me and me.Character and me.Character:FindFirstChild('HumanoidRootPart')
 self.meId=me and me.UserId
 self.mePos=root and root:IsA('BasePart') and root.Position or nil
 local camera=workspace.CurrentCamera
 self.seeMe=self.mePos
 self.seeEye=self.mePos and camera and camera.CFrame.Position or nil
 self:stepWade(root and root:IsA('BasePart') and root or nil,now)
 local vac=self.ctx.field and self.ctx.field.vac
 local vacOn=vac~=nil and vac.on==true and vac.mouth~=nil
 if V.TOUCH_RUBBLE then
  if vacOn then self:vacuumDust(vac,now) end
  self:countResting(now)
 end
 for part,entry in pairs(self.dust) do
  local keeper=entry.keeper
  local collected=entry.units<entry.initial or (part:GetAttribute('CollectedAt') or 0)>0
  if V.TOUCH_RUBBLE then
   -- Collected (all or part): that share of the pile flies to its owner,
   -- the pieces one after another.
   local share=(part:GetAttribute('CollectedAt') or 0)>0 and 1 or (entry.initial>0 and 1-entry.units/entry.initial or 1)
   -- A vacuum drone on this pile (Helpers, HelperVac): what the server has
   -- taken (TookFrac) goes up its hose, nearest the nozzle first.
   local hoseKey=part.Parent and part:GetAttribute('HelperVac') or entry.hoseKey
   if hoseKey then
    entry.hoseKey=hoseKey
    local took=math.max(tonumber(part:GetAttribute('TookFrac')) or 0,share)
    if (part:GetAttribute('CollectedAt') or 0)>0 then took=1 end
    -- (Counted from what was left when the drone came: pieces the player's
    -- vacuum took before do not count.)
    if not entry.hoseFrom then
     local live=0
     for _,f in ipairs(entry.frags) do if not f.dead and not f.flyAt and not f.pull and not f.hoseAt then live+=1 end end
     entry.hoseFrom={frac=tonumber(part:GetAttribute('TookFrac')) or 0,live=live}
     entry.hoseFrom.frac=math.min(entry.hoseFrom.frac,math.max(0,took-1e-3))
    end
    local base=entry.hoseFrom
    local want=math.ceil(base.live*math.clamp((took-base.frac)/math.max(1e-3,1-base.frac),0,1)-1e-6)
    local sent=entry.hoseSent or 0
    if sent<want then
     local hose=V.HOSES[hoseKey]
     local to=hose and hose.mouth
     local wait={}
     for _,f in ipairs(entry.frags) do
      if not f.dead and not f.flyAt and not f.pull and not f.hoseAt then self:unpark(f);table.insert(wait,f) end
     end
     if to then table.sort(wait,function(a,b) return ((a.pos or a.from)-to).Magnitude<((b.pos or b.from)-to).Magnitude end) end
     local n=0
     for _,f in ipairs(wait) do
      if sent>=want then break end
      f.hoseAt=now+.07*n;f.hoseKey=hoseKey;f.flyFrom=f.pos or f.from;f.flyK=f.scale;f.flyDur=nil
      n+=1;sent+=1
     end
     entry.hoseSent=sent
    end
   end
   -- (With the vacuum running, it takes the pile's pieces itself, one at a
   -- time; the rest fly to the backpack once it is off.)
   if share>0 and not vacOn and not V.VACUUM_ONLY and not hoseKey then
    local want=math.ceil(#entry.frags*share-1e-6)
    local gone=0
    local wait={}
    for _,f in ipairs(entry.frags) do
     if f.dead or f.flyAt or f.pull then gone+=1 else self:unpark(f);table.insert(wait,f) end
    end
    if gone<want and #wait>0 then
     -- Nearest piece first, so the pile is pulled up toward you in a wave.
     local to=self:rubbleTarget(entry.owner)
     if to then table.sort(wait,function(a,b) return ((a.pos or a.from)-to).Magnitude<((b.pos or b.from)-to).Magnitude end) end
     local step=math.min(.032,.5/math.max(1,want-gone))
     local n=0
     for _,f in ipairs(wait) do
      if gone>=want then break end
      f.flyAt=now+step*n;f.flyFrom=f.pos or f.from;f.flyK=f.scale
      n+=1;gone+=1
     end
     entry.flyTotal=(entry.flyTotal or 0)+n
    end
   end
   if part.Parent and entry.units>0 and not entry.fallback and now-entry.born>1.2
    and DigCube.rubbleScale(workspace:GetServerTimeNow()-(entry.bornAt or workspace:GetServerTimeNow()),entry.life)>V.AGE_GONE then
    local any=false
    for _,f in ipairs(entry.frags) do if not f.dead then any=true;break end end
    if not any then self:dustPebble(entry,now) end
   end
  elseif collected and keeper and not keeper.dead and not keeper.flyAt then
   keeper.flyAt=now;keeper.flyFrom=keeper.pos;keeper.flyK=keeper.scale
  end
  if collected then entry.paid=true end
  if not part.Parent and entry.paid and not entry.goneAt then
   -- Paid for, and the server has dropped its part (2 s after the credit),
   -- but the vacuum has not taken every piece yet (owner, Nov 24: "there
   -- are still chunks disappearing while vacuuming"). The pieces stay for
   -- the vacuum.
   -- They lie where they are until the vacuum takes them (only from its
   -- cone: owner, "it sometimes sucks from the side and back"), and crumble
   -- after PAID_KEEP.
   entry.paidGone=entry.paidGone or now
   local left=false
   for _,f in ipairs(entry.frags) do
    if not f.dead and not f.flyAt and not f.pull then
     left=true
     if now-entry.paidGone>PAID_KEEP then f.dust=nil;f.keeper=nil;f.settledAt=now;f.fadeT=1;f.at=math.min(f.at,now-f.T-f.wait) end
    end
   end
   if not left then
    local busy=false
    for _,f in ipairs(entry.frags) do if not f.dead then busy=true;break end end
    if not busy then entry.goneAt=now end
   end
  elseif not part.Parent then
   -- Never collected: the pebble crumbles like the rest.
   if not entry.goneAt then
    entry.goneAt=now
    if keeper and not keeper.dead and not keeper.flyAt then keeper.at=math.min(keeper.at,now-keeper.T-keeper.wait) end
   end
   if now-entry.goneAt>3 then self.dust[part]=nil end
  end
 end
end

-- Down in the pit the light changes: the open-sky fill drops and the
-- exposure comes down a little, so the pit reads as a shaded hole and the
-- beams, gems and break lights are the bright things in it. Client-local;
-- the authored daylight is restored when the player climbs out (and on
-- teardown). A dim warm lamp on the player keeps the walls near them from
-- going flat.
-- Gentler than before (owner: the pastel look, not a dark hole): the pit
-- still dims a little so glowing things stand out down there.
local PIT_FILL=.72 -- ambient light kept at full depth
local PIT_EXPOSURE=-.18 -- exposure change at full depth
function V:stepPitLight(depth: number,dt: number)
 local lighting=game:GetService('Lighting')
 local was=self.pitDepth or 0
 local target=self:reduced() and 0 or depth
 local shade=was+(target-was)*math.clamp(dt*2.5,0,1)
 if math.abs(shade-target)<.002 then shade=target end
 -- With the day cycle (Nov 24) the light keeps changing, so the shade is
 -- handed to its writer rather than written over a stale snapshot.
 if self.ctx.pitShade then
  if shade~=was then self.pitDepth=shade;self.ctx.pitShade(1-(1-PIT_FILL)*shade,PIT_EXPOSURE*shade) end
  return
 end
 if shade==was and (shade==0 or self.pitBase) then return end
 if not self.pitBase then
  if shade<=0 then return end
  self.pitBase={ambient=lighting.Ambient,outdoor=lighting.OutdoorAmbient,exposure=lighting.ExposureCompensation}
 end
 self.pitDepth=shade
 local base=self.pitBase
 local fill=1-(1-PIT_FILL)*shade
 lighting.Ambient=base.ambient:Lerp(Color3.new(0,0,0),1-fill)
 lighting.OutdoorAmbient=base.outdoor:Lerp(Color3.new(0,0,0),1-fill)
 lighting.ExposureCompensation=base.exposure+PIT_EXPOSURE*shade
 if shade<=0 then self:restorePitLight() end
end
function V:restorePitLight()
 if self.ctx.pitShade then
  if (self.pitDepth or 0)~=0 then self.pitDepth=0;self.ctx.pitShade(1,0) end
  return
 end
 local base=self.pitBase
 if not base then return end
 local lighting=game:GetService('Lighting')
 lighting.Ambient=base.ambient;lighting.OutdoorAmbient=base.outdoor;lighting.ExposureCompensation=base.exposure
 self.pitBase=nil;self.pitDepth=0
end
function V:stepLamp(dt: number)
 if not self.cube then return end
 local character=Players.LocalPlayer and Players.LocalPlayer.Character
 local root=character and character:FindFirstChild('HumanoidRootPart')
 local depth=0
 self.inPit=false
 if root and root:IsA('BasePart') then
  local l=root.Position-self.origin
  local W=self.cube.width
  if l.X>=-2 and l.X<=W+2 and l.Z>=-2 and l.Z<=W+2 then
   -- 0 on the ground beside the pit, 1 about twelve studs down and below.
   depth=math.clamp((self.cube.height+1-l.Y)/12,0,1)
   self.inPit=depth>=V.PIT_SEE
   -- The layer under your feet and its ore, for the HUD's Depth row
   -- (owner, Nov 22: the loop was not fun; going deeper is where the
   -- money is, so say how deep you are and what is down there).
   local L=DigCube.layerAt(self.cube,math.clamp(l.Y-3.2,0,self.cube.height-.01))
   local ore=DigCube.ORES[DigCube.layerTier(L)]
   local player=Players.LocalPlayer
   if player:GetAttribute('MA_DigLayer')~=L then
    player:SetAttribute('MA_DigLayer',L);player:SetAttribute('MA_DigLayers',#self.cube.layers)
    player:SetAttribute('MA_DigOre',ore.name);player:SetAttribute('MA_DigOreColor',Color3.fromRGB(ore.color[1],ore.color[2],ore.color[3]))
   end
  end
 end
 self:stepPitLight(depth,dt)
 -- (Rock between the camera and you turns see-through while you dig:
 -- Invisicam, set by the server, which alone may change it.)
 local lamp=self.lamp
 if depth<=0 then
  if lamp then lamp.Enabled=false end
  return
 end
 if not lamp or lamp.Parent~=root then
  if lamp then lamp:Destroy() end
  lamp=Instance.new('PointLight');lamp.Name='DigLamp';lamp.Shadows=false
  lamp.Color=Color3.fromRGB(255,234,200);lamp.Range=22
  lamp.Parent=root;self.lamp=lamp
 end
 lamp.Enabled=true
 lamp.Brightness=.15+.5*depth
end

function V:stepPad(now: number)
 local pad=self.pad;if not pad or not self.cube then return end
 local character=Players.LocalPlayer and Players.LocalPlayer.Character
 local root=character and character:FindFirstChild('HumanoidRootPart')
 pad.Transparency=.2+.08*math.sin(now*3)
 if not root or not root:IsA('BasePart') or now<(self.launchedAt or 0)+1.2 then return end
 local offset=root.Position-self.padAt
 if Vector3.new(offset.X,0,offset.Z).Magnitude<3.6 and offset.Y<6 then
  self.launchedAt=now
  local rise=self.cube.height+8
  local up=math.sqrt(2*workspace.Gravity*rise)
  root.AssemblyLinearVelocity=Vector3.new(16,up,0)
  if self.ctx.audio then self.ctx.audio:play('crystal_split',root.Position,{rockSize=3}) end
 end
end

function V:inputBegan(input: InputObject,processed: boolean)
 if processed then return end
 if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
  self.pressAt=os.clock();self.pressPosition=Vector2.new(input.Position.X,input.Position.Y)
 end
end

function V:inputEnded(input: InputObject,processed: boolean)
 if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
 local at,position=self.pressAt,self.pressPosition
 self.pressAt=nil
 if processed or not at or not position or os.clock()-at>.45 then return end
 if (Vector2.new(input.Position.X,input.Position.Y)-position).Magnitude>14 then return end
 if os.clock()<self.tapAt+.3 then return end
 local rock=self.holder and self.holder:FindFirstChild('Rock')
 local camera=workspace.CurrentCamera;if not camera or not rock then return end
 local ray=camera:ViewportPointToRay(position.X,position.Y)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={rock}
 local hit=workspace:Raycast(ray.Origin,ray.Direction*400,params)
 if not hit then return end
 self.tapAt=os.clock()
 self.ctx.command:FireServer('DigFocus',{point=hit.Position})
 self:puff(hit.Position+hit.Normal*.2,Color3.fromRGB(255,226,160),.6,5)
end

function V:clearSparkles()
 for _,sp in pairs(self.sparkles or {}) do sp.part:Destroy() end
 self.sparkles={}
 for _,part in pairs(self.hints) do part:Destroy() end
 self.hints={}
end
-- A soft column of sparkles over a cell (no light, no text).
function V:sparkle(name: string,color: Color3,size: number,rate: number,span: number): BasePart
 local part=fxPart(self.fx,name,color)
 part.Transparency=1;part.Size=Vector3.new(span,.2,span)
 local emitter=Instance.new('ParticleEmitter')
 emitter.Texture='rbxasset://textures/particles/sparkles_main.dds'
 emitter.Color=ColorSequence.new(color)
 emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,size),NumberSequenceKeypoint.new(1,0)})
 emitter.Lifetime=NumberRange.new(.7,1.2);emitter.Rate=rate;emitter.Speed=NumberRange.new(2,5)
 emitter.SpreadAngle=Vector2.new(25,25);emitter.LightEmission=.3
 emitter.EmissionDirection=Enum.NormalId.Top;emitter.Parent=part
 return part
end
-- Where a cell shows on the rock from above: the first rock surface over
-- its middle (the cell's own top once it is open).
function V:surfaceOver(id: number,params: RaycastParams,rock: Instance?): Vector3
 local c=self.cube.cells[id]
 local top=self.origin+Vector3.new(c.cx,self.cube.height+8,c.cz)
 local hit=rock and workspace:Raycast(top,Vector3.new(0,-(self.cube.height+12),0),params)
 return hit and hit.Position or self.origin+Vector3.new(c.cx,c.y1,c.cz)
end
-- Gold sparkles on the rock surface above each treasure pocket still in the
-- rock: something to spot, tap and dig toward. A Needler's hints (the
-- player's DigHints, 'id:tier;..') mark gem cells near its breaks with a
-- smaller sparkle in the gem's own color until they expire or break.
function V:stepSparkles(now: number)
 if not self.cube or now<(self.sparkleAt or 0) then return end
 self.sparkleAt=now+.8
 self.sparkles=self.sparkles or {}
 local rock=self.holder and self.holder:FindFirstChild('Rock')
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include
 params.FilterDescendantsInstances=rock and {rock} or {}
 -- (Treasure sparkles over the surface are off: owner, Nov 25, gems hidden
 -- and "a lot more rare". V.TREASURE_SPARKLES brings them back.)
 for id in pairs(V.TREASURE_SPARKLES and self.cube.treasure or {}) do
  local sp=self.sparkles[id]
  if self.cube.removed[id] then
   if sp then sp.part:Destroy();self.sparkles[id]=nil end
  else
   local at=self:surfaceOver(id,params,rock)
   if not sp then
    sp={part=self:sparkle('TreasureSparkle',Color3.fromRGB(255,222,120),.4,5,3)};self.sparkles[id]=sp
   end
   sp.part.CFrame=CFrame.new(at+Vector3.yAxis*.15)
  end
 end
 local list=Players.LocalPlayer and Players.LocalPlayer:GetAttribute('DigHints')
 local want={}
 -- 'chunk:id:tier;...': only this chunk's.
 local mine=self.holder and self.holder:GetAttribute('Chunk')
 if type(list)=='string' then
  for key,id,tier in string.gmatch(list,'([%-%d]+_[%-%d]+):(%d+):(%d+)') do
   if key==mine then want[tonumber(id) :: number]=tonumber(tier) end
  end
 end
 for id,part in pairs(self.hints) do
  if not want[id] or self.cube.removed[id] then part:Destroy();self.hints[id]=nil end
 end
 for id,tier in pairs(want) do
  local c=self.cube.cells[id]
  if c and not self.cube.removed[id] then
   local part=self.hints[id]
   if not part then
    local ore=DigCube.ORES[math.clamp(tier,1,#DigCube.ORES)]
    part=self:sparkle('DigHint',rgb(ore.color),.25,4,math.clamp(c.radius,.8,2.5));self.hints[id]=part
   end
   part.CFrame=CFrame.new(self:surfaceOver(id,params,rock)+Vector3.yAxis*.12)
  end
 end
end

-- Frostbite leaves the rock around its breaks brittle (the holder's
-- 'Brittle' list): each brittle cell wears a thin frost slab on its top,
-- which fades when the cell recovers or breaks.
local FROST=Color3.fromRGB(200,240,255)
function V:clearFrost()
 for _,slab in pairs(self.frost) do slab.model:Destroy() end
 self.frost={}
end
function V:syncBrittle()
 if not self.holder or not self.cube then return end
 local list=self.holder:GetAttribute('Brittle')
 local want={}
 if type(list)=='string' then for id in string.gmatch(list,'%d+') do want[tonumber(id) :: number]=true end end
 local now=os.clock()
 for id,slab in pairs(self.frost) do
  if not want[id] and not slab.fadeAt then slab.fadeAt=now end
 end
 for id in pairs(want) do
  local slab=self.frost[id]
  local c=self.cube.cells[id]
  if slab and slab.fadeAt and not self.cube.removed[id] then
   slab.fadeAt=nil
   for _,part in ipairs(slab.parts) do part.Transparency=.6 end
  elseif not slab and c and not self.cube.removed[id] then
   local model=Instance.new('Model');model.Name='DigFrost'
   local parts={}
   for _,w in ipairs(DigCube.polyWedges(DigCube.grown(c.poly,.05),c.y1+.005,c.y1+.065)) do
    local part=fxPart(model,'FrostSlab',FROST,'WedgePart')
    part.Material=Enum.Material.Ice;part.Transparency=.6
    part.Size=Vector3.new(w.size[1],w.size[2],w.size[3])
    part.CFrame=CFrame.fromMatrix(self.origin+Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
     Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
    table.insert(parts,part)
   end
   model.Parent=self.fx
   self.frost[id]={model=model,parts=parts}
  end
 end
end
function V:stepFrost(now: number)
 for id,slab in pairs(self.frost) do
  if not slab.fadeAt and self.cube and self.cube.removed[id] then slab.fadeAt=now end
  if slab.fadeAt then
   local u=(now-slab.fadeAt)/.4
   if u>=1 then slab.model:Destroy();self.frost[id]=nil
   else for _,part in ipairs(slab.parts) do part.Transparency=.6+.4*u end end
  end
 end
end

-- Meteor rock, coloured (owner, Dec 8: "Acutally change the color fo the
-- cells they hit, not just the debris"). While a landed meteor's rock lasts
-- (Meteors.ROCK studs round it, until RockUntil), every cell of it open on
-- top wears a coat: its whole prism, a hair outside the rock, in the rock's
-- own colour drawn METEOR_COAT toward the meteor's, so its top and its
-- walls change colour. A fresh one comes on at the meteor's hot colour and
-- cools to the tint over METEOR_COOL. A cell that breaks loses its coat at
-- once, and the cell under it, now open, takes one at the next look; when
-- the rock ends they all fade. Field:meteorRock (MeteorView, every half
-- second) says which cells; Field:meteorRockStep (every frame) cools and
-- fades. The tops stand a step higher cell to cell (METEOR_COAT_STEP), so
-- where two coats overlap at a shared edge they never z-fight; the lowest
-- is METEOR_COAT_LIFT over the cell, clear of the biome skin (.03 over it).
-- A coat whose cube was rebuilt goes too.
V.METEOR_COAT=.55
V.METEOR_COAT_LIFT=.1
V.METEOR_COAT_STEP=.004
V.METEOR_COOL=1.2
function V:meteorCoat(key: string,center: Vector3,radius: number,color: Color3,hot: Color3?,alive: boolean,now: number)
 local coats=self.meteorCoats
 if not coats then coats={};self.meteorCoats=coats end
 local cube=self.cube;local o=self.origin
 local want={}
 if alive and cube and o then
  local r2=radius*radius
  for id,c in ipairs(cube.cells) do
   if not cube.removed[id] and c.poly and #c.poly>=3 then
    local dx,dz=o.X+c.cx-center.X,o.Z+c.cz-center.Z
    if dx*dx+dz*dz<=r2 then
     local open=c.layer==1
     if not open then for _,a in ipairs(DigCube.above(cube,id)) do if cube.removed[a] then open=true;break end end end
     if open then want[id]=true end
    end
   end
  end
 end
 for id,coat in pairs(coats) do
  if coat.key==key and not coat.fadeAt and (coat.cube~=cube or not want[id]) then coat.fadeAt=now;coat.fade=alive and .15 or 1.5 end
 end
 for id in pairs(want) do
  local old=coats[id]
  if not old or old.fadeAt then
   if old then old.model:Destroy() end
   local c=cube.cells[id]
   local base=DigCube.layerColor(cube,c.layer,c.cx,c.cz)
   local tint=Color3.fromRGB(base[1],base[2],base[3]):Lerp(color,V.METEOR_COAT)
   local model=Instance.new('Model');model.Name='MeteorCoat'
   local parts={}
   local top=c.y1+V.METEOR_COAT_LIFT+V.METEOR_COAT_STEP*(id%6)
   for _,w in ipairs(DigCube.polyWedges(DigCube.grown(c.poly,.03),c.y0,top)) do
    local part=fxPart(model,'MeteorCoat',hot or tint,'WedgePart')
    part.Material=ROCK;part.MaterialVariant=ROCK_VARIANT
    part.Size=Vector3.new(w.size[1],w.size[2],w.size[3])
    part.CFrame=CFrame.fromMatrix(o+Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
     Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
    table.insert(parts,part)
   end
   model.Parent=self.fx
   coats[id]={key=key,cube=cube,model=model,parts=parts,tint=tint,hot=hot,born=now}
  end
 end
end
-- Cools fresh coats, takes a broken cell's at once, fades the rest out.
-- True while any are left.
function V:meteorCoatStep(now: number): boolean
 local coats=self.meteorCoats
 if not coats or next(coats)==nil then return false end
 local cube=self.cube
 for id,coat in pairs(coats) do
  if not coat.fadeAt and (coat.cube~=cube or (cube and cube.removed[id])) then coat.fadeAt=now;coat.fade=.15 end
  if coat.fadeAt then
   local u=(now-coat.fadeAt)/coat.fade
   if u>=1 or not coat.model.Parent then coat.model:Destroy();coats[id]=nil
   else for _,part in ipairs(coat.parts) do part.Transparency=u end end
  elseif coat.hot then
   local u=math.clamp((now-coat.born)/V.METEOR_COOL,0,1)
   local col=coat.hot:Lerp(coat.tint,u*u*(3-2*u))
   for _,part in ipairs(coat.parts) do part.Color=col end
   if u>=1 then coat.hot=nil end
  end
 end
 return next(coats)~=nil
end

function V:update()
 local now=os.clock()
 self:stepSparkles(now)
 self:stepBeams(now)
 self:stepHolds(now)
 self:stepCracks(now)
 self:stepSplits(now)
 self:stepDust(now)
 self:stepShards(now)
 self:stepWaves()
 self:stepLights(now)
 self:stepVeins(now)
 self:stepGeodes(now)
 self:stepCombo(now)
 self:stepArcs(now)
 self:stepShots(now)
 self:stepFrost(now)
 -- In the field the lamp follows the chunk you are in (V.newField).
 if not self.ctx.field then self:stepLamp(math.clamp(now-(self.lastStep or now),0,.25)) end
 self.lastStep=now
 if not self.ctx.field or self.ctx.pad then
  self:stepPad(now)
  self:stepShowcase(now)
 end
end

-- The drone gallery (replaces the Nov 22 rock mesh test area, whose big
-- overlapping signs showed from the whole dig): a row of display rocks on
-- the open ground west of the dig cube, each looping one drone type's own
-- way of breaking rock (the same SIG process the real pieces run), with a
-- small sign readable only from beside it. Local only: no drones, rewards
-- or collisions.
-- Only the six active types (owner: "6 drones or less" for now).
local SHOWCASE={
 {code='L',name='STRIKER',sub='cuts terraced pits'},
 {code='Z',name='LANCER',sub='drills a hole'},
 {code='C',name='CHARGER',sub='stamps a crater'},
 {code='N',name='NEEDLER',sub='chips bits out'},
 {code='B',name='BALLCASTER',sub='swells, then pops'},
 {code='I',name='FROSTBITE',sub='freezes it'},
 {code='P',name='RAMIEL',sub='chars, lifts, blasts'},
 {code='G',name='CRESCENT',sub='slashes it apart'},
 {code='M',name='STARFALL',sub='a star bursts on it'},
 {code='V',name='STORMCALLER',sub='lightning scorches it'},
}
local SHOW_PERIOD=4.4
local SHOW_STAR={charge=.9,flight=.72,land=1.62}
local SHOW_WORK=3.2 -- seconds of work; the rest holds the result
V.SHOWCASE=SHOWCASE
function V:buildShowcase()
 local o=self.origin
 local ground=o.Y+self.cube.height
 local root=Instance.new('Folder');root.Name='DroneGallery';root.Parent=self.fx
 self.showcase={root=root,stations={}}
 local stone=self:colorAt(self.cube.height-.01)
 for i,def in ipairs(SHOWCASE) do
  local at=Vector3.new(o.X-9,ground,o.Z+4+(i-1)*8)
  local plinth=fxPart(root,'GalleryPlinth',Color3.fromRGB(96,98,112));plinth.Size=Vector3.new(6.2,1,6.2)
  plinth.CFrame=CFrame.new(at+Vector3.new(0,.5,0));plinth.CastShadow=true
  local pivot=at+Vector3.new(0,2.6,0)
  local sign=Instance.new('BillboardGui');sign.Name='GallerySign';sign.Adornee=plinth;sign.Size=UDim2.fromOffset(150,38)
  sign.StudsOffsetWorldSpace=Vector3.new(0,4.6,0);sign.MaxDistance=34;sign.LightInfluence=0;sign.Parent=plinth
  local title=Instance.new('TextLabel');title.BackgroundTransparency=1;title.Size=UDim2.new(1,0,.58,0);title.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
  title.TextScaled=true;title.TextColor3=V.primaryColor(def.code):Lerp(Color3.new(1,1,1),.3);title.TextStrokeTransparency=.55;title.Text=def.name;title.Parent=sign
  local sub=Instance.new('TextLabel');sub.BackgroundTransparency=1;sub.Position=UDim2.fromScale(0,.58);sub.Size=UDim2.new(1,0,.42,0);sub.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Medium)
  sub.TextScaled=true;sub.TextColor3=Color3.fromRGB(240,242,248);sub.TextStrokeTransparency=.6;sub.Text=def.sub;sub.Parent=sign
  local station={def=def,pivot=pivot}
  table.insert(self.showcase.stations,station)
  -- An octagon of rock, like a small dug chunk (two halves for the Halver).
  local poly={}
  for k=0,7 do local a=k*math.pi/4+math.pi/8;table.insert(poly,{math.cos(a)*2.7,math.sin(a)*2.7}) end
  local random=Random.new(i*977)
  local rnd=function() return random:NextNumber() end
  local shapes={}
  if def.code=='H' then
   for side=-1,1,2 do table.insert(shapes,{poly=cutPoly(poly,0,0,-side,0),y0=-1.6,y1=0,color=stone,side=side}) end
  else
   for n,q in ipairs(DigCube.voronoiSplit(poly,3,rnd)) do
    table.insert(shapes,{poly=q,y0=-1.6,y1=0,color=stone:Lerp(Color3.new(0,0,0),.05*(n-1))})
   end
  end
  local sig=SIG[def.code]
  local rec=RockChunks.build(shapes,DigCube.voronoiSplit,rnd,sig and sig.tileArea,sig and sig.maxTiles)
  if rec then
   rec.model.Parent=root;RockChunks.setPose(rec,CFrame.new(pivot));station.rec=rec
   if sig then
    -- A stand-in for a worked piece, so the gallery runs the real process.
    station.proxy={code=def.code,sig=sig,hit=Vector3.zero,thick=1.6,radius=2.7,primary=V.primaryColor(def.code),model=root,
     pivot=pivot,owned=true,mesh=rec,normal=def.code=='H' and Vector3.xAxis or nil,planeAt=pivot+Vector3.new(0,-.1,0)}
    if sig.build then sig.build(self,station.proxy) end
   end
  end
 end
end
-- Progress over one loop, the way each type's work actually arrives:
-- slams and pulses in steps, darts in small steps, beams smoothly.
local function showProgress(code: string,t: number): number
 local u=math.clamp(t/SHOW_WORK,0,1)
 if code=='C' then return math.min(1,math.floor(t/.75)*.25)
 elseif code=='Z' then return math.min(1,math.floor(t/.6)*.2)
 elseif code=='G' then return math.min(1,math.floor(t/.8)*.25)
 elseif code=='V' then return math.min(1,math.floor(t/1.05)*.34)
 elseif code=='M' then return t>=SHOW_STAR.land and 1 or 0
 elseif code=='N' then return math.min(1,math.floor(t/.25)*.08)
 end
 return u
end
function V:stepShowcase(now: number)
 if not self.cube then return end
 -- A dev gallery, shown only with the MiningAway attribute HubShowcases=true
 -- (blind playtest: it stood in the first player's plot, Studio and live,
 -- with no word of what it was).
 local world=workspace:FindFirstChild('MiningAway')
 if not (world and world:GetAttribute('HubShowcases')==true) then
  if self.showcase then
   for _,st in ipairs(self.showcase.stations) do if st.rec then RockChunks.destroy(st.rec) end end
   self.showcase.root:Destroy();self.showcase=nil
  end
  return
 end
 if not self.showcase or self.showcase.generation~=self.generation then
  if self.showcase then
   for _,st in ipairs(self.showcase.stations) do if st.rec then RockChunks.destroy(st.rec) end end
   self.showcase.root:Destroy()
  end
  self:buildShowcase();self.showcase.generation=self.generation
 end
 local camera=workspace.CurrentCamera
 -- The gallery star moves every frame (the rocks below step at 30 fps).
 if StrikeArt and not self:reduced() then
  for _,st in ipairs(self.showcase.stations) do
   if st.def.code=='M' and (not camera or (camera.CFrame.Position-st.pivot).Magnitude<80) then
    StrikeArt.prepare()
    st.star=st.star or StrikeArt.newStar(self.showcase.root)
    local t=now%SHOW_PERIOD
    local from,to=st.pivot+Vector3.new(2,8,-1),st.pivot+Vector3.yAxis*.9
    if t<SHOW_STAR.land then StrikeArt.stepStar(st.star,from,to,t,SHOW_STAR.charge,SHOW_STAR.flight,math.floor(now/SHOW_PERIOD)%7+.5,now)
    else StrikeArt.hideStar(st.star) end
   end
  end
  StrikeArt.stepImpacts(os.clock())
 end
 if now-(self.showcase.stepAt or -1)<1/30 then return end
 self.showcase.stepAt=now
 local reduced=self:reduced()
 for _,st in ipairs(self.showcase.stations) do
  local rec=st.rec
  if rec and not rec.dead and (not camera or (camera.CFrame.Position-st.pivot).Magnitude<80) then
   local def=st.def
   local t=now%SHOW_PERIOD
   local cycle=math.floor(now/SHOW_PERIOD)
   if cycle~=st.cycle then
    st.cycle=cycle;st.fired={};RockChunks.reset(rec)
    local proxy=st.proxy
    if proxy then
     proxy.order=nil;proxy.goneAt=nil;proxy.hits=0;proxy.hitAt=nil;proxy.sweepSet=nil;proxy.ringAt=nil
     proxy.slamAt=nil;proxy.pulseAt=nil;proxy.meshSlam=nil;proxy.meshPulse=nil;proxy.meshAt=nil
     proxy.cuts=nil;proxy.cutDirs=nil
    end
   end
   local function once(key: string,at: number): boolean
    if t>=at and not st.fired[key] then st.fired[key]=true;return true end
    return false
   end
   local proxy=st.proxy
   if proxy then
    local p=showProgress(def.code,t)
    if p~=proxy.progress and (def.code=='C' or PULSE_CODES[def.code]) and p>0 then
     if def.code=='C' then proxy.slamAt=now else proxy.pulseAt=now end
     -- the new attacks draw their own strike on the display rock
     if not reduced and def.code=='G' then
      local k=(proxy.hits or 0)+1
      local d=Vector3.new(math.cos(k*2.2),0,math.sin(k*2.2))
      proxy.cutDirs=proxy.cutDirs or {};proxy.cutDirs[k]=d
      self:slashShot(st.pivot+Vector3.yAxis*.9,d,false,true)
     elseif not reduced and def.code=='V' then
      self:boltShot(st.pivot+Vector3.new(1.5,9,0),st.pivot+Vector3.yAxis*.9+Vector3.new(math.random()-.5,0,math.random()-.5),false,.8,true)
     end
    end
    if def.code=='M' and StrikeArt and not reduced and once('star',SHOW_STAR.land) then
     StrikeArt.starImpact(self.showcase.root,st.pivot,os.clock(),.8)
    end
    proxy.progress=p
    local lift=proxy.sig.lift and proxy.sig.lift(p) or 0
    RockChunks.setPose(rec,CFrame.new(st.pivot+Vector3.yAxis*lift))
    self:stepSignature(proxy,rec,now,t<SHOW_WORK)
   else
    -- The Striker: the classic ripple and crack pops, with the stage jump.
    local random=self.random
    if t<SHOW_WORK and not reduced then
     local r=MESH_DEFAULT.ripple
     local beat=.7+.3*math.sin(now*math.pi*2*2.2)
     RockChunks.step(rec,now,{ripple={amp=r.amp*1.4*beat,len=r.len,speed=r.speed,glow=r.glow,center=Vector3.zero},glowColor=V.primaryColor('L')})
    else
     RockChunks.step(rec,now,{})
    end
    if once('a',.8) then RockChunks.burst(rec,now,Vector3.zero,BURST.L,random,1);RockChunks.hop(rec,now,random,.7) end
    if once('b',2) then RockChunks.burst(rec,now,Vector3.zero,BURST.L,random,1.3);RockChunks.hop(rec,now,random,1) end
    if once('c',3.1) then RockChunks.burst(rec,now,Vector3.zero,BURST.L,random,1.4);RockChunks.hop(rec,now,random,1) end
   end
  end
 end
end
-- (Owner, Nov 25: "debris shrinks into tiny weird piles if you leave and
-- come back": a chunk view is torn down 88 studs away and its rubble went
-- with it; the piles came back as a single pebble each.) Before a view goes,
-- the resting pieces of every pile still on the server are set aside on the
-- field, whole, keyed by the server's dust part; addDust puts them back when
-- the view is built again.
-- Studio-only tallies of the rubble keeping (LocalPlayer attributes
-- DbgPilesKept, DbgPiecesBack, DbgFallback ...), for checking it in Play.
function V.dbg(name,n)
 if not game:GetService('RunService'):IsStudio() then return end
 local me=game:GetService('Players').LocalPlayer
 if me then me:SetAttribute(name,(me:GetAttribute(name) or 0)+(n or 1)) end
end
-- A pile's identity that survives streaming (a streamed-out dust part comes
-- back as a new instance): its owner, birth time and place.
function V.pileKey(part: Instance): string
 local at=(part :: any).Position
 return tostring(part:GetAttribute('Owner'))..'|'..tostring(part:GetAttribute('Born'))..'|'..math.floor(at.X*4+.5)..','..math.floor(at.Z*4+.5)
end
function V:keepRubble()
 local field=self.ctx.field
 local keep=field and field.keep
 V.dbg('DbgViewsGone')
 if not keep then V.dbg('DbgNoKeep');return end
 for part,entry in pairs(self.dust) do
  if part.Parent and not entry.goneAt and (entry.units or 0)>0 then
   local kept={}
   for _,f in ipairs(entry.frags) do
    if not f.dead and not f.flyAt and not f.pull and not f.vanishing and stays(f) then
     if not f.settled then self:settle(f) end
     for _,q in ipairs(f.parts) do q.part.Parent=nil end
     table.insert(kept,f)
    end
   end
   if #kept>0 then keep[V.pileKey(part)]={frags=kept,born=entry.born,at=os.clock()};V.dbg('DbgPilesKept');V.dbg('DbgPiecesKept',#kept) end
  end
 end
end
function V:destroy()
 self.dead=true
 if self.keepOnDestroy then local ok,err=pcall(function() self:keepRubble() end);if not ok then warn('[DigField] keepRubble: '..tostring(err)) end else V.dbg('DbgNoKeepFlag') end
 for _,c in ipairs(self.connections) do c:Disconnect() end
  if self.lamp then self.lamp:Destroy() end
 self:restorePitLight()
 self:endWalkBonus()
 self:endWade()
 self.fx:Destroy()
end

-- ===== The dig field on this client =====
local Field={}
Field.__index=Field
V.Field=Field
-- Rock bits (owner, Nov 26: "ALL mining should shoot off new small rock
-- bits with trails just for more pizzaz"). Every hit (V:crackHit: every
-- drone's crack step and every shovel scoop), every break (V:burst) and
-- the shovel's toss throws a few small chips of the rock's own colour on
-- short arcs, each drawing a thin fading trail. Hand-flown (no physics),
-- pooled (V.BITS.max), skipped with reduced motion. Your own work throws
-- more than other players'.
V.BITS={live={},free={},folder=nil,stepAt=nil,max=90,gravity=62,earth=Color3.fromRGB(150,124,98)}
function V.bitPart(): any
 local B=V.BITS
 local b=table.remove(B.free)
 if b then return b end
 if not B.folder or not B.folder.Parent then
  local f=Instance.new('Folder');f.Name='DigRockBits';f.Parent=workspace;B.folder=f
 end
 local part=Instance.new('Part');part.Name='RockBit';part.Anchored=true;part.CanCollide=false;part.CanQuery=false;part.CanTouch=false
 part.CastShadow=false;part.Material=ROCK;part.MaterialVariant=ROCK_VARIANT;part.TopSurface=Enum.SurfaceType.Smooth;part.BottomSurface=Enum.SurfaceType.Smooth
 part.CFrame=CFrame.new(0,-400,0);part.Parent=B.folder
 local a0=Instance.new('Attachment');a0.Position=Vector3.new(0,.09,0);a0.Parent=part
 local a1=Instance.new('Attachment');a1.Position=Vector3.new(0,-.09,0);a1.Parent=part
 local trail=Instance.new('Trail');trail.Attachment0=a0;trail.Attachment1=a1;trail.FaceCamera=true
 trail.Lifetime=.2;trail.MinLength=.04;trail.LightEmission=0;trail.LightInfluence=1;trail.Enabled=false
 trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.25),NumberSequenceKeypoint.new(1,1)})
 trail.WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,.15)})
 trail.Parent=part
 return {part=part,trail=trail,a0=a0,a1=a1}
end
-- `n` bits from `at` in `color`; `dir` leans them (else straight up and
-- out); `power` scales speed and size.
function V.rockBits(at: Vector3,color: Color3,n: number,power: number?,dir: Vector3?,random: Random?,rise: number?)
 local B=V.BITS
 local r=random or Random.new()
 local k=power or 1
 for _=1,n do
  if #B.live>=B.max then break end
  local b=V.bitPart()
  local size=r:NextNumber(.14,.3)*math.clamp(k,.7,1.4)
  local a=r:NextNumber(0,math.pi*2)
  local side=Vector3.new(math.cos(a),0,math.sin(a))
  local lean=dir and Vector3.new(dir.X,0,dir.Z) or Vector3.zero
  local flat=(side+lean*1.4)
  flat=flat.Magnitude>1e-3 and flat.Unit or side
  local v=flat*r:NextNumber(5,11)*k+Vector3.yAxis*r:NextNumber(9,17)*k*(rise or 1)
  local tone=color:Lerp(r:NextNumber()<.5 and Color3.new(1,1,1) or Color3.new(0,0,0),r:NextNumber(0,.16))
  b.part.Size=Vector3.one*size;b.part.Color=tone
  groundPiece(b.part,DigCube.groundKind(at.X,at.Z),true)
  b.trail.Color=ColorSequence.new(tone:Lerp(Color3.new(1,1,1),.35),tone)
  b.a0.Position=Vector3.new(0,size*.42,0);b.a1.Position=Vector3.new(0,-size*.42,0)
  b.part.CFrame=CFrame.new(at)
  b.trail:Clear();b.trail.Enabled=true
  b.pos=at;b.vel=v;b.size=size;b.born=os.clock();b.life=r:NextNumber(.45,.8)
  b.spin=Vector3.new(r:NextNumber(-14,14),r:NextNumber(-14,14),r:NextNumber(-14,14));b.rot=CFrame.Angles(r:NextNumber(0,6),r:NextNumber(0,6),r:NextNumber(0,6))
  b.floor=at.Y-6
  table.insert(B.live,b)
 end
end
function V.stepBits(now: number)
 local B=V.BITS
 local dt=math.clamp(now-(B.stepAt or now),0,.05);B.stepAt=now
 for i=#B.live,1,-1 do
  local b=B.live[i]
  local age=(now-b.born)/b.life
  if age>=1 then
   table.remove(B.live,i)
   b.trail.Enabled=false;b.part.CFrame=CFrame.new(0,-400,0)
   table.insert(B.free,b)
  else
   b.vel=Vector3.new(b.vel.X*(1-dt*1.2),b.vel.Y-B.gravity*dt,b.vel.Z*(1-dt*1.2))
   local pos=b.pos+b.vel*dt
   -- A bit that reaches its floor skids and stops its fall.
   if pos.Y<b.floor then pos=Vector3.new(pos.X,b.floor,pos.Z);b.vel=Vector3.new(b.vel.X*.5,math.abs(b.vel.Y)*.25,b.vel.Z*.5) end
   b.pos=pos
   b.rot*=CFrame.Angles(b.spin.X*dt,b.spin.Y*dt,b.spin.Z*dt)
   -- Shrinks away over its last third.
   local s=b.size*math.clamp((1-age)/.33,0,1)
   if math.abs(b.part.Size.X-s)>.005 then b.part.Size=Vector3.one*math.max(.02,s) end
   b.part.CFrame=CFrame.new(pos)*b.rot
  end
 end
end
-- The rock colour under a world point, from whichever chunk view holds it.
function V.rockColorAt(views: any,at: Vector3): Color3?
 for _,view in pairs(views) do
  local cube=view.cube
  local o=view.origin
  if cube and o and at.X>=o.X and at.Z>=o.Z and at.X<=o.X+cube.width and at.Z<=o.Z+cube.width then
   return view:colorAt(math.clamp(at.Y-o.Y,0,cube.height-.01),at.X-o.X,at.Z-o.Z)
  end
 end
 return nil
end
-- The shovel bites (CrewView:biteShovel): bits off the blade, more as the
-- cell gives. On the bite that will finish the cell, its break is played
-- here at once (sounds, dirt spray, a big throw of bits) instead of after
-- the server's break op comes back: the op's own break then only brings
-- the rubble (V:burst skips what was already played).
V.SHOVEL_PREDICT=nil
function Field:shovelBite(at: Vector3,progress: number,final: boolean,toward: Vector3?)
 if self.ctx.reduced and self.ctx.reduced() then return end
 local color=V.rockColorAt(self.views,at) or V.BITS.earth
 V.rockBits(at,color:Lerp(V.BITS.earth,.35),math.floor(4+4*progress),.85+.3*progress,toward,nil,.45)
 self:hitFlash(at,final and 1.8 or 1+.5*progress,final and .12 or .08)
 if not final then return end
 V.SHOVEL_PREDICT={at=os.clock(),point=at}
 -- One small camera beat for the break (the blows have none).
 if self.ctx.beat then self.ctx.beat('Crack',at,workspace:GetServerTimeNow(),1) end
 local fx=ROLE_FX.S
 local audio=self.ctx.audio
 if audio then
  for _,cue in ipairs(fx.sounds) do audio:play(cue.cue,at,{pitch=cue.pitch or 1,level=cue.level or 1}) end
 end
 for _,view in pairs(self.views) do
  if view.cube and view.fx then view:spray(at,fx.spray,true);break end
 end
 V.rockBits(at,color,12,1.1,toward,nil,.5)
end
-- The pickaxe's target (owner, Nov 29: "hand mining is still not
-- satisfying. it is also unclear WHAT you are hitting"). The cell a blow at
-- world `at` lands on, picked exactly as the server's scene.digShovel picks
-- it: the cell the point is in, else the top cell under it, then whatever
-- rock still lies over that. (view, cell id, chunk key) or nil.
-- The cells of a view the server never digs (Server F.blocked, marked fixed
-- there by DigCube.markFixed; the client's cube has no such list): the
-- landing slab, the ground sell station and the teleport pads. (Playtest,
-- Dec 6: next to the landing the pickaxe's outline sat on the grey slab and
-- every blow there was refused, with nothing to say so.) Worked out once a view.
local function neverDugCells(view: any): {[number]:boolean}
 local cube,o=view.cube,view.origin
 if view.neverDug and view.neverDugCube==cube then return view.neverDug end
 local set={}
 local circles={}
 if DigCube.LANDING and DigCube.HUB_GROUND_R<=0 then table.insert(circles,{0,0,DigCube.LANDING.r}) end
 if DigCube.SELL then table.insert(circles,{DigCube.SELL.x,DigCube.SELL.z,DigCube.SELL.clear}) end
 for _,e in ipairs(DigCube.EXTRACT.sites) do table.insert(circles,{e[1],e[2],DigCube.EXTRACT.clear}) end
 for id,c in ipairs(cube.cells) do
  for _,r in ipairs(circles) do
   local x,z=r[1]-o.X,r[2]-o.Z
   if c.maxX>x-r[3] and c.minX<x+r[3] and c.maxZ>z-r[3] and c.minZ<z+r[3] and DigCube.polyDistance(c.poly,x,z)<r[3] then set[id]=true;break end
  end
 end
 view.neverDug=set;view.neverDugCube=cube
 return set
end
function Field:shovelCell(at: Vector3): (any?,number?,string?)
 local i,j=DigCube.chunkAt(at.X,at.Z)
 local key=DigCube.chunkKey(i,j)
 local view=self.views[key]
 local cube=view and view.cube
 if not cube or not view.origin then return nil end
 local o=view.origin
 local lx,lz=at.X-o.X,at.Z-o.Z
 local id=DigCube.cellAtPoint(cube,lx,at.Y-o.Y,lz)
 if not id then
  for L=1,#cube.layers do
   local c=DigCube.cellAt(cube,L,lx,lz)
   if c and not cube.removed[c] then id=c;break end
  end
 end
 if not id then return nil end
 for _=1,(DigCube.diggable(cube,id) and 0 or 4) do
  local over
  for _,u in ipairs(DigCube.above(cube,id)) do if not cube.removed[u] then over=u;break end end
  if not over then break end
  id=over
 end
 -- Deep Dig (Shops.GEAR 'depth'): no outline and no blow on rock deeper than you can dig.
 local depth=Players.LocalPlayer and Players.LocalPlayer:GetAttribute('MA_DigDepth')
 if type(depth)=='number' and cube.cells[id].layer>depth then return nil end
 if (cube.fixed and cube.fixed[id]) or (cube.sealed and cube.sealed[id]) or view.sealedIds[id] or (view.geodes[id] and not view.geodes[id].vein) then return nil end
 if neverDugCells(view)[id] then return nil end
 return view,id,key
end
-- Rock a blow can break near `from`, looking `toward` first (CrewView
-- digTarget, when what you clicked cannot be dug: rock deeper than your dig
-- tool, a sealed cell, a hole). Fans out from straight ahead to all round,
-- near to far, and returns a point just inside the top of the first cell
-- shovelCell accepts, or nil. (Dec 3: with the short reach and one layer of
-- depth, a click into your own pit hit rock that was too deep and nothing
-- broke; the blow now goes to the nearest rock that will.)
function Field:shovelNear(from: Vector3,toward: Vector3,reach: number): Vector3?
 local flat=Vector3.new(toward.X,0,toward.Z)
 flat=flat.Magnitude>1e-3 and flat.Unit or Vector3.zAxis
 for _,turn in ipairs({0,.45,-.45,.9,-.9,1.5,-1.5,2.2,-2.2,math.pi}) do
  local dir=CFrame.Angles(0,turn,0):VectorToWorldSpace(flat)
  for dist=1.5,reach,1.5 do
   local x,z=from.X+dir.X*dist,from.Z+dir.Z*dist
   local i,j=DigCube.chunkAt(x,z)
   local view=self.views[DigCube.chunkKey(i,j)]
   local cube=view and view.cube
   if cube and view.origin then
    local o=view.origin
    for L=1,#cube.layers do
     local c=DigCube.cellAt(cube,L,x-o.X,z-o.Z)
     if c and not cube.removed[c] then
      local at=Vector3.new(x,o.Y+cube.cells[c].y1-.35,z)
      if math.abs(at.Y-from.Y)<12 and self:shovelCell(at) then return at end
      break
     end
    end
   end
  end
 end
 return nil
end
-- The top rock under x,z: its view, cell id and a point just inside its top.
function Field:topCellAt(x: number,z: number): (any?,number?,Vector3?)
 local i,j=DigCube.chunkAt(x,z)
 local view=self.views[DigCube.chunkKey(i,j)]
 local cube=view and view.cube
 if not cube or not view.origin then return nil end
 local o=view.origin
 for L=1,#cube.layers do
  local c=DigCube.cellAt(cube,L,x-o.X,z-o.Z)
  if c and not cube.removed[c] then return view,c,Vector3.new(x,o.Y+cube.cells[c].y1-.35,z) end
 end
 return nil
end
-- The pickaxe's cell (owner, Dec 4 later: "when mining with the pickaxe it
-- should ALWAYS be the cell in front of the one you are standing on in the
-- direction of where you are looking so that you do not fall down. of course
-- if there is nothing left it mines the one under you, but it should
-- prioritize that one"). Walking out from `from` along `toward`, the first
-- rock that is not the cell under you; a little to either side if straight
-- ahead is a hole or cannot be dug; then the cell under you. A point just
-- inside its top, or nil.
function Field:shovelAhead(from: Vector3,toward: Vector3,reach: number): Vector3?
 local flat=Vector3.new(toward.X,0,toward.Z)
 flat=flat.Magnitude>1e-3 and flat.Unit or Vector3.zAxis
 local underView,under,underAt=self:topCellAt(from.X,from.Z)
 -- (Owner, Dec 6: "it just chooses seemingly random cells". The cell you
 -- have started on is the one you finish: while it still stands in reach
 -- and is not behind you, every blow goes to it, however the line ahead
 -- shifts as you turn.)
 local kept=self:shovelKept(from,flat,reach)
 if kept then return kept end
 for _,turn in ipairs({0,.3,-.3,.6,-.6}) do
  local dir=CFrame.Angles(0,turn,0):VectorToWorldSpace(flat)
  for dist=.75,reach,.75 do
   local view,c,at=self:topCellAt(from.X+dir.X*dist,from.Z+dir.Z*dist)
   if view and not (view==underView and c==under) then
    -- (the first cell past yours on this line: dig it, or try the next line)
    if at and math.abs(at.Y-from.Y)<12 and self:shovelCell(at) then
     local mid=self:cellTop(view,c)
     -- (its middle, unless that is past your reach: the server would drop the blow)
     if mid and Vector3.new(mid.X-from.X,0,mid.Z-from.Z).Magnitude<=reach then return mid end
     return at
    end
    break
   end
  end
 end
 if underAt and self:shovelCell(underAt) then return underAt end
 return nil
end
-- A point just inside the top of cell `id`, at its middle (so a blow aimed
-- at a cell never lands on the line between two).
function Field:cellTop(view: any,id: number): Vector3?
 local cube=view and view.cube
 local c=cube and cube.cells[id]
 if not c or not view.origin or not c.poly or #c.poly<3 then return nil end
 local x,z=0,0
 for _,v in ipairs(c.poly) do x+=v[1];z+=v[2] end
 x/=#c.poly;z/=#c.poly
 local o=view.origin
 local at=Vector3.new(o.X+x,o.Y+c.y1-.35,o.Z+z)
 -- (a cell that is not convex round its mean: keep the caller's own point)
 local v2,id2=self:shovelCell(at)
 if v2~=view or id2~=id then return nil end
 return at
end
-- The cell your last blows went into, if it is still there to hit.
function Field:shovelKept(from: Vector3,flat: Vector3,reach: number): Vector3?
 local last=self.predict
 if not last or os.clock()-last.at>DigCube.SHOVEL.forget or last.hits>=last.need-1e-6 then return nil end
 local view=self.views[last.key]
 local cube=view and view.cube
 if not cube or cube.removed[last.id] then return nil end
 local at=self:cellTop(view,last.id)
 if not at then return nil end
 local d=Vector3.new(at.X-from.X,0,at.Z-from.Z)
 if d.Magnitude>reach+.8 or math.abs(at.Y-from.Y)>=12 then return nil end
 if d.Magnitude>1.5 and d.Unit:Dot(flat)<.3 then return nil end
 return at
end
-- Is world point `at` in the cell you stand on (from)?
function Field:underfoot(from: Vector3,at: Vector3): boolean
 local uv,u=self:topCellAt(from.X,from.Z)
 local v,id=self:shovelCell(at)
 return uv~=nil and uv==v and u==id
end
-- What the next blow does, here and now instead of a round trip later: the
-- cell's blows so far (this client's own count, else the server's last
-- MA_ShovelDig for it) plus this one's `power`. Returns the progress after
-- it (0..1) and whether it breaks the cell; stepShovels draws it at once.
-- Ground no blow breaks (the landing plot).
function Field:solidAt(at: Vector3): boolean
 return DigCube.neverDug(at.X,at.Z)
end
function Field:predictShovel(at: Vector3,power: number): (number?,boolean)
 local view,id,key=self:shovelCell(at)
 if not view or not id then return nil,false end
 local clock=os.clock()
 local need=math.max(1,DigCube.shovelHits(view.cube,id))
 local last=self.predict
 local hits=0
 local mine=last~=nil and last.key==key and last.id==id and clock-last.at<=DigCube.SHOVEL.forget
 if mine then hits=last.hits end
 -- The server's count for this cell wins once the last blow has had time
 -- to get there and back (a blow it dropped, or a break it did not make).
 if not mine or clock-last.at>.6 then
  local raw=Players.LocalPlayer and Players.LocalPlayer:GetAttribute('MA_ShovelDig')
  local named=false
  if type(raw)=='string' then
   local k,c,p,n=string.match(raw,'^([^|]+)|(%d+)|([%d%.]+)|(%d+)$')
   if k==key and tonumber(c)==id then named=true;hits=(tonumber(p) or 0)*(tonumber(n) or need) end
  end
  -- Predicted broken but still standing and the server has nothing on it.
  if mine and not named and hits>=need-1e-6 then hits=0 end
 end
 hits+=power
 self.predict={key=key,id=id,hits=hits,need=need,at=clock}
 self.aimKickAt=clock
 return math.min(1,hits/need),hits>=need-1e-6
end
-- The outline round the cell the next blow lands on: thin raised white
-- strips along its top edges, riding up with the cell as it is worked, a
-- little thicker for a moment after each blow. `at` nil hides it.
local AIM_COLOR=Color3.fromRGB(255,251,240)
local AIM_W,AIM_H=.17,.09
function Field:aimShovel(at: Vector3?)
 local aim=self.aim
 if not aim then
  local folder=Instance.new('Folder');folder.Name='PickaxeAim';folder.Parent=workspace
  aim={folder=folder,parts={}};self.aim=aim
 end
 local view,id
 if at then view,id=self:shovelCell(at) end
 local used=0
 if view and id then
  local cube=view.cube;local c=cube.cells[id];local o=view.origin
  local proxy=view.crackCells[id]
  local top=DigCube.SKIN_LIFT
  if proxy and not proxy.dead and proxy.core and proxy.code=='S' then top=SHOVEL_TOP+(proxy.core.CFrame.Position.Y-proxy.pivot.Y) end
  local y=o.Y+c.y1+top+AIM_H*.5+.03
  local kick=math.clamp(1-(os.clock()-(self.aimKickAt or -10))/.16,0,1)
  local w=AIM_W*(1+1.3*kick)
  local poly=c.poly
  for k=1,#poly do
   local a,b=poly[k],poly[k%#poly+1]
   local pa=Vector3.new(o.X+a[1],y,o.Z+a[2])
   local pb=Vector3.new(o.X+b[1],y,o.Z+b[2])
   local len=(pb-pa).Magnitude
   if len>.05 then
    used+=1
    local part=aim.parts[used]
    if not part then
     part=fxPart(aim.folder,'AimEdge',AIM_COLOR);part.Material=Enum.Material.SmoothPlastic
     aim.parts[used]=part
    end
    part.Size=Vector3.new(w,AIM_H,len+w)
    part.CFrame=CFrame.lookAt((pa+pb)*.5,pb)
    part.Transparency=.05
   end
  end
 end
 for k=used+1,#aim.parts do
  local part=aim.parts[k]
  if part.Transparency<1 then part.Transparency=1;part.CFrame=CFrame.new(0,-500,0) end
 end
 return view~=nil
end
-- The shovel's toss at the end of a scoop: a few clods off the blade.
function Field:shovelToss(at: Vector3,toward: Vector3)
 if self.ctx.reduced and self.ctx.reduced() then return end
 local color=V.rockColorAt(self.views,at-Vector3.yAxis*1.5) or V.BITS.earth
 V.rockBits(at,color:Lerp(V.BITS.earth,.5),3,.7,toward)
end

-- The pick's contact: a white star of light where it struck, gone in a
-- tenth of a second (bigger for the blow that breaks the cell).
function Field:hitFlash(at: Vector3,size: number,life: number)
 self.hitFlashes=self.hitFlashes or {}
 local part=fxPart(workspace,'PickFlash',Color3.new(1,1,1))
 part.Shape=Enum.PartType.Ball;part.Material=Enum.Material.Neon;part.Size=Vector3.one*size*.4;part.CFrame=CFrame.new(at+Vector3.yAxis*.25)
 local light=Instance.new('PointLight');light.Color=Color3.fromRGB(255,244,220);light.Range=size*4;light.Brightness=2.5;light.Shadows=false;light.Parent=part
 table.insert(self.hitFlashes,{part=part,light=light,at=os.clock(),size=size,life=life})
end
function Field:stepHitFlashes(now: number)
 local list=self.hitFlashes
 if not list then return end
 for k=#list,1,-1 do
  local f=list[k]
  local u=(now-f.at)/f.life
  if u>=1 then f.part:Destroy();table.remove(list,k)
  else
   f.part.Size=Vector3.one*f.size*(.4+.6*math.sqrt(u))
   f.part.Transparency=u*u
   f.light.Brightness=2.5*(1-u)
  end
 end
end
function V.newField(ctx: any)
 local self=setmetatable({ctx=ctx,views={},connections={},tapAt=0,scanAt=0,building=false,lampView=nil,keep={}},Field)
 self.vac=DigVacuum.new({command=ctx.command,audio=ctx.audio,vacuum=ctx.vacuum,reduced=ctx.reduced,beat=ctx.beat,bagFull=ctx.bagFull,pickups=ctx.pickups,
  streakEnd=function(n: number) self:streakBonus(n,ctx.audio) end})
 -- Dig gems come in on a rope (GemTether), not through the vacuum.
 self.tether=GemTether.new({command=ctx.command,audio=ctx.audio,reduced=ctx.reduced,bagFull=ctx.bagFull,pickups=ctx.pickups,
  surfaceY=function(at: Vector3) return self:surfaceY(at) end,
  rock=function() return ctx.world:FindFirstChild('DigField') end})
 table.insert(self.connections,UIS.InputBegan:Connect(function(input,processed) V.inputBegan(self :: any,input,processed) end))
 table.insert(self.connections,UIS.InputEnded:Connect(function(input,processed) self:inputEnded(input,processed) end))
 return self
end
function Field:root(): BasePart?
 local character=Players.LocalPlayer and Players.LocalPlayer.Character
 local root=character and character:FindFirstChild('HumanoidRootPart')
 return root and root:IsA('BasePart') and root or nil
end
-- Chunk views for holders within FIELD.VIEW of the character (or the camera
-- focus); a view goes once it is FIELD.VIEW+24 away or its holder left.
function Field:scan()
 -- Set-aside rubble whose pile never came back (collected or crumbled on
 -- the server while you were away, DigCube.RUBBLE_LIFE at most) is let go.
 for key,kept in pairs(self.keep) do
  if os.clock()-kept.at>(DigCube.RUBBLE_KEEP and V.KEEP_AWAY or DigCube.RUBBLE_LIFE)+10 then
   for _,f in ipairs(kept.frags) do for _,q in ipairs(f.parts) do q.part:Destroy() end end
   self.keep[key]=nil
  end
 end
 local folder=self.ctx.world:FindFirstChild('DigField')
 local root=self:root()
 local camera=workspace.CurrentCamera
 local at=root and root.Position or (camera and camera.Focus.Position) or nil
 for key,view in pairs(self.views) do
  local gone=not view.holder or view.holder.Parent~=folder
  if not gone and at then
   local i,j=DigCube.parseChunkKey(key)
   gone=DigCube.chunkDistance(i :: number,j :: number,at.X,at.Z)>DigCube.FIELD.VIEW+24
  end
  if gone then
   if self.lampView==view then self.lampView=nil end
   -- (Only for distance: a chunk that left the server takes its rubble.)
   view.keepOnDestroy=view.holder~=nil and view.holder.Parent==folder
   view:destroy();self.views[key]=nil
  end
 end
 if not folder or not at then return end
 -- The top layer's ground look (server DigCube.TOP_LOOK), for rubble and pieces.
 local top=folder:GetAttribute('TopColor')
 if top and top.R and not DigCube.TOP_LOOK then DigCube.TOP_LOOK={color={top.R*255,top.G*255,top.B*255}} end
 for _,holder in ipairs(folder:GetChildren()) do
  local key=holder:GetAttribute('Chunk')
  local i,j=DigCube.parseChunkKey(key)
  local reach=holder:GetAttribute('Rendered')==true and DigCube.FIELD.VIEW or DigCube.FIELD.VIEW_IDLE
  if i and j and not self.views[key] and DigCube.chunkDistance(i,j,at.X,at.Z)<=reach then
   local ctx=table.clone(self.ctx)
   ctx.holder=holder;ctx.field=self
   ctx.pad=DigCube.FIELD.PINNED[1]~=nil and i==DigCube.FIELD.PINNED[1][1] and j==DigCube.FIELD.PINNED[1][2]
   self.views[key]=V.chunkView(ctx)
  end
 end
 -- Chunks round you still building (Interface.Boot keeps the loading
 -- screen up until there are none).
 local pending=0
 for _,view in pairs(self.views) do if view.building~=nil or view.ready~=nil then pending+=1 end end
 local lp=Players.LocalPlayer
 if lp and lp:GetAttribute('MA_GroundPending')~=pending then lp:SetAttribute('MA_GroundPending',pending) end
end
function Field:update()
 local now=os.clock()
 if now>=self.scanAt then self.scanAt=now+.5;self:scan() end
 self.vac:step(now)
 self.tether:step(now)
 for _,view in pairs(self.views) do if view.cube then view:update() end end
 self:stepShovels(now)
 self:stepHitFlashes(now)
 self:stepShares(now)
 V.stepBits(now)
 self:stepLamp(now)
 self:stepDeposits(now)
 self:stepPacks(now)
end
-- The bag, client driven (owner, Nov 26: "THE UI THAT THE VACUUM FILLS UP
-- AS IT SUCKS ... STILL DOES NOT RESPOND", "just make it client driven
-- completely ... then just check the TOTAL on the server", then "it is super
-- janky and somtimes the number does not go up!").
-- Each piece of yours that goes in takes an equal part of what is left of
-- its pile (rubbleArrive), so the last piece left always finishes the pile,
-- even one redrawn after you walked away or with pieces that sank. Whole
-- units per pile, rounded up (V.unitsUpTo, the server's rubbleUnitsUpTo):
-- a pile's first piece in moves the number. V.BAG.mine counts those units;
-- the server counts the same (MA_RubbleUnits, published with the bag), so
-- the HUD shows bag units + mine - server and lands exactly on the server.
-- Each pile ahead of the server is reported ({part,f}) until its TookFrac
-- catches up (an autosave can hold it a few seconds), for up to 20 s.
-- Then (owner, Nov 26, later: "you suck up rocks, and the ui reacts, but
-- nothing in the numbers changes ... just let them get money"): every
-- piece in is one unit (rubbleArrive), V.BAG.mine counts pieces, and every
-- report carries it ({total=bag.mine,piles=}); the server pays whatever of
-- the total it has not paid yet, so MA_RubbleUnits lands on it. It is sent
-- while the server is behind, whether or not any pile still matches, so
-- nothing the vacuum took is lost to a pile the server dropped or a report
-- turned away. The piles' fractions now only move the piles.
function V.unitsUpTo(units: number,frac: number): number return math.ceil(units*frac-1e-6) end
-- A vacuum streak ended (owner, Dec 6: "when it runs out your strreak goes
-- away, and then you get a bonus in your bar"): DigCube.vacBonus(n) more
-- units, as much as the bag has room for, go on top of the pieces you
-- took (V.BAG.mine) and the next report names the streak ({n,units}) so
-- the server allows them. The HUD's bar shows it (MA_VacBonus, this client
-- only: serial|units|tier): "+N" flies from over you into the bar and lands
-- at V.BONUS_ARRIVE with this chime (Dec 8: the fire whoosh went with the
-- fire).
V.BONUS_ARRIVE=.8 -- (TacticalHUD BONUS_ARRIVE: the same)
function Field:streakBonus(n: number,audio: any)
 local me=Players.LocalPlayer
 if not me then return end
 local want=DigCube.vacBonus(n)
 if want<=0 then return end
 local bag=V.BAG
 local cap=tonumber(me:GetAttribute('BackpackCapacity')) or 0
 local units=tonumber(me:GetAttribute('BackpackUnits')) or 0
 local server=tonumber(me:GetAttribute('MA_RubbleUnits')) or 0
 local mine=bag.mine or server
 local room=cap>=1e8 and want or math.floor(cap-(units+math.max(0,mine-server)))
 local b=math.min(want,room)
 if b<=0 then return end
 bag.mine=mine+b;bag.changed=true
 bag.bonus={n=n,units=b}
 V.BONUS_SERIAL=(V.BONUS_SERIAL or 0)+1
 local tier=DigCube.vacTier(n)
 me:SetAttribute('MA_VacBonus',string.format('%d|%d|%d',V.BONUS_SERIAL,b,tier))
 if audio then
  task.delay(V.BONUS_ARRIVE,function() audio:play('sale_gem',nil,{level=.5+.08*tier,pitch=.94+.06*tier}) end)
 end
end
V.BAG={mine=nil,changed=false,sendAt=0,heldAt=nil,pieces=0}
function Field:stepShares(now: number)
 local me=Players.LocalPlayer
 if not me then return end
 local bag=V.BAG
 local clock=os.clock()
 local server=tonumber(me:GetAttribute('MA_RubbleUnits')) or 0
 -- Start from the server (a new client, or the server ahead).
 if bag.mine==nil or bag.mine<server then bag.mine=server;bag.changed=true end
 local send={}
 for _,view in pairs(self.views) do
  for part,entry in pairs(view.dust or {}) do
   if entry.owner==me.UserId and (entry.frac or 0)>0 and part.Parent
    and (tonumber(part:GetAttribute('TookFrac')) or 0)<entry.frac and clock<(entry.sendUntil or 0) then
    if #send<24 then table.insert(send,{part=part,f=entry.frac}) end
   end
  end
 end
 if (#send>0 or bag.mine>server) and now>=bag.sendAt and self.ctx.command then
  bag.sendAt=now+.12
  local report={total=bag.mine,piles=send,bonus=bag.bonus}
  bag.bonus=nil
  pcall(function() self.ctx.command:FireServer('CollectRubble',report) end)
 end
 -- The server behind and not moving for 12 s while being told the total
 -- (a save that never landed): line up with it rather than show rock it
 -- never got. (A long run keeps the client a little ahead the whole time;
 -- each step the server takes starts the wait again.)
 if bag.mine>server and server<=(bag.server or -1) then
  bag.heldAt=bag.heldAt or now
  if now-bag.heldAt>12 then bag.mine=server;bag.changed=true;bag.heldAt=nil end
 else bag.heldAt=nil end
 bag.server=server
 if bag.changed then
  bag.changed=false
  me:SetAttribute('MA_RubbleMine',bag.mine)
  me:SetAttribute('MA_BagPieces',bag.pieces)
 end
end
-- Every player's shovel at work (server MA_ShovelDig 'chunk|cell|progress|need'):
-- the cell cracks a step with each scoop, in the shovel's own look (ROLE_FX.S),
-- until its break op. Shown for a while after the last scoop.
function Field:stepShovels(now: number)
 self.shovelSeen=self.shovelSeen or {}
 local me=Players.LocalPlayer
 for _,player in ipairs(Players:GetPlayers()) do
  local raw=player:GetAttribute('MA_ShovelDig')
  local seen=self.shovelSeen[player]
  if type(raw)~='string' then self.shovelSeen[player]=nil;continue end
  if not seen or seen.raw~=raw then seen={raw=raw,at=now};self.shovelSeen[player]=seen end
  if now-seen.at>DigCube.SHOVEL.forget then continue end
  local key,id,progress=string.match(raw,'^([^|]+)|(%d+)|([%d%.]+)')
  local view=key and self.views[key]
  if view and view.cube and tonumber(id) then
   local cell=tonumber(id) :: number
   if view.cube.removed[cell] then continue end
   local owned=player==me
   if owned then view.mine[cell]=true end
   local pr=tonumber(progress) or 0
   local cutting=now-seen.at<.6
   -- Your own blow is drawn when it lands (predictShovel), not a round trip later.
   local guess=owned and self.predict
   if guess and guess.key==key and guess.id==cell and now-guess.at<=DigCube.SHOVEL.forget then
    pr=math.max(pr,math.min(.9999,guess.hits/guess.need));cutting=cutting or now-guess.at<.6
    guess.drawn=true
   end
   view:crackStage(tostring(cell),pr,now,V.primaryColor('S'),owned,cutting,'S',nil)
   if guess and guess.drawn then local proxy=view.crackCells[cell];if proxy then proxy.punchAt=guess.at end end
  end
 end
 -- A blow on a cell the server has not named yet (the first on it).
 local guess=self.predict
 if guess and not guess.drawn and now-guess.at<=DigCube.SHOVEL.forget then
  local view=self.views[guess.key]
  if view and view.cube and not view.cube.removed[guess.id] then
   view.mine[guess.id]=true
   view:crackStage(tostring(guess.id),math.min(.9999,guess.hits/guess.need),now,V.primaryColor('S'),true,now-guess.at<.6,'S',nil)
   local proxy=view.crackCells[guess.id];if proxy then proxy.punchAt=guess.at end
  end
 end
 if guess then guess.drawn=nil end
end
V.TREASURE_SPARKLES=false
-- (Unused since Nov 26: the old 'Backpack_' pack it decorated is no longer
-- drawn, so this finds no pack and draws nothing; the bag shows as the grey
-- pack's five drawers, Presentation.Helpers.)
-- The backpack on every player's back fills with rock as their bag fills
-- (owner, Nov 25: "you should get full of rock and have to sell"). Client's
-- renderBackpacks draws the pack ('Backpack_<UserId>' in the presentation
-- folder); here rock heaps out of its open top in the colour of what you
-- last picked up, a padded panel behind it swells with the load, and the
-- whole lot jolts as each load goes in. Sold, it empties.
local PACK_ROCKS=10
local function packSlots(random: Random): {any}
 local slots={}
 for k=1,PACK_ROCKS do
  local row=math.floor((k-1)/4)
  local col=(k-1)%4
  local s=random:NextNumber(.36,.58)*(row==2 and .85 or 1)
  table.insert(slots,{x=(col-1.5)*.32+random:NextNumber(-.06,.06),z=random:NextNumber(-.14,.14),y=.05+row*.22+s*.3,size=s,
   rot=CFrame.Angles(random:NextNumber(0,6.28),random:NextNumber(0,6.28),random:NextNumber(0,6.28)),tone=random:NextNumber(-.08,.08)})
 end
 return slots
end
function Field:stepPacks(now: number)
 local folder=workspace:FindFirstChild('MiningAwayPresentation')
 self.packs=self.packs or {}
 local dt=math.clamp(now-(self.packAt or now),0,.1);self.packAt=now
 local present={}
 for _,player in ipairs(Players:GetPlayers()) do
  present[player]=true
  local model=folder and folder:FindFirstChild('Backpack_'..player.UserId)
  local pack=model and model:FindFirstChild('Pack')
  local rec=self.packs[player]
  if rec and (not pack or rec.model~=model) then
   for _,r in ipairs(rec.rocks) do r:Destroy() end
   rec.bulge:Destroy();self.packs[player]=nil;rec=nil
  end
  if pack and pack:IsA('BasePart') then
   if not rec then
    local random=Random.new(player.UserId%100000+7)
    rec={model=model,rocks={},slots=packSlots(random),fill=0,units=0,jolt=-10,color=Color3.fromRGB(150,132,112)}
    local bulge=Instance.new('Part');bulge.Name='PackBulge';bulge.Material=Enum.Material.Fabric;bulge.Color=pack.Color:Lerp(Color3.new(0,0,0),.08)
    bulge.Anchored=true;bulge.CanCollide=false;bulge.CanQuery=false;bulge.CanTouch=false;bulge.CastShadow=true;bulge.Size=Vector3.new(1.2,1.3,.05)
    bulge.Parent=model;rec.bulge=bulge
    for k,slot in ipairs(rec.slots) do
     local r=Instance.new('Part');r.Name='PackRock';r.Material=Enum.Material.Slate;r.Size=Vector3.one*slot.size
     r.Anchored=true;r.CanCollide=false;r.CanQuery=false;r.CanTouch=false;r.CastShadow=false;r.Transparency=1;r.Parent=model
     rec.rocks[k]=r
    end
    self.packs[player]=rec
   end
   local units=player:GetAttribute('BackpackUnits')
   local cap=player:GetAttribute('BackpackCapacity')
   units=type(units)=='number' and units or 0;cap=type(cap)=='number' and cap or 10
   local ratio=cap>=1e8 and 0 or math.clamp(units/math.max(1,cap),0,1)
   if units>rec.units then
    rec.jolt=now
    -- The colour of what just went in (MA_Collect carries it).
    local raw=player:GetAttribute('MA_Collect')
    if type(raw)=='string' and raw~=rec.collectRaw then
     rec.collectRaw=raw
     local ok,c=pcall(function() return game:GetService('HttpService'):JSONDecode(raw) end)
     if ok and type(c)=='table' and c.r and c.g and c.b then rec.color=Color3.fromRGB(c.r,c.g,c.b) end
    end
   end
   rec.units=units
   rec.fill+=(ratio-rec.fill)*math.min(1,dt*(ratio<rec.fill and 14 or 6))
   local k=1-math.clamp((now-rec.jolt)/.24,0,1)
   local frame=pack.CFrame*CFrame.new(0,-.06*k,0)
   local top=pack.Size.Y*.5
   for i,r in ipairs(rec.rocks) do
    local shown=rec.fill*PACK_ROCKS>=i-.6
    if shown and r.Transparency>=1 then r.Color=rec.color:Lerp(Color3.new(0,0,0),.12+rec.slots[i].tone) end
    r.Transparency=shown and 0 or 1
    if shown then
     local slot=rec.slots[i]
     r.CFrame=frame*CFrame.new(slot.x,top+slot.y+.1*k,slot.z-.05)*slot.rot
    end
   end
   local depth=.05+.5*rec.fill
   rec.bulge.Size=Vector3.new(1.2+.15*rec.fill,1.3+.1*rec.fill,depth)
   rec.bulge.CFrame=frame*CFrame.new(0,-.05,pack.Size.Z*.5+depth*.5-.02)
  end
 end
 for player,rec in pairs(self.packs) do
  if not present[player] then for _,r in ipairs(rec.rocks) do r:Destroy() end;rec.bulge:Destroy();self.packs[player]=nil end
 end
end
-- Deposits seen from afar (DigCube.DEPOSIT, owner Nov 25: the ores system).
-- The rock only builds near you, so past the outcrop's own crystals each
-- deposit shows as a slow glint in its ore's colour (the game's own lens
-- glint), sized by how rich it is. It is gone once its surface is dug.
-- Deposits come from the world seed and the chunk's generation (1 for a
-- chunk nobody has loaded), the same numbers the server builds from.
local DEPOSIT_GLINT='rbxassetid://77624818077620'
local DEPOSIT_SEE=170 -- studs: farthest glint
local DEPOSIT_HANDOFF={52,70} -- studs: the glint fades out as the crystals come in
local DEPOSIT_GLINT_SIZE={3,4.2,6}
function Field:depositsOf(seed: number,i: number,j: number,generation: number): {any}
 self.depositCache=self.depositCache or {}
 local key=i..'_'..j..'_'..generation
 local list=self.depositCache[key]
 if not list then list=DigCube.chunkDeposits(seed,i,j,generation);self.depositCache[key]=list end
 return list
end
function Field:depositMarker(dep: any): any
 local ore=DigCube.ORES[dep.tier]
 local color=Color3.fromRGB(ore.color[1],ore.color[2],ore.color[3])
 local part=Instance.new('Part');part.Name='DepositGlint';part.Anchored=true;part.CanCollide=false;part.CanQuery=false;part.CanTouch=false
 part.Transparency=1;part.Size=Vector3.one*.2;part.CastShadow=false
 part.Position=Vector3.new(dep.x,DigCube.GROUND+1.6+dep.size*.5,dep.z)
 local size=DEPOSIT_GLINT_SIZE[dep.size] or 3
 -- Studs up close, never smaller than a few pixels far off (a glint, not a speck).
 local gui=Instance.new('BillboardGui');gui.Size=UDim2.new(size*.75,10,size*.75,10);gui.LightInfluence=0;gui.AlwaysOnTop=false
 gui.MaxDistance=DEPOSIT_SEE+20;gui.Parent=part
 local glow=Instance.new('ImageLabel');glow.BackgroundTransparency=1;glow.Image='rbxasset://textures/ui/AvatarExperience/glowLight.png'
 glow.ImageColor3=color;glow.Size=UDim2.fromScale(1.4,1.4);glow.Position=UDim2.fromScale(-.2,-.2);glow.ImageTransparency=.6;glow.Parent=gui
 local star=Instance.new('ImageLabel');star.BackgroundTransparency=1;star.Image=DEPOSIT_GLINT;star.ImageColor3=color:Lerp(Color3.new(1,1,1),.35)
 star.Size=UDim2.fromScale(1,1);star.Parent=gui
 local core=Instance.new('ImageLabel');core.BackgroundTransparency=1;core.Image=DEPOSIT_GLINT;core.ImageColor3=Color3.new(1,1,1)
 core.AnchorPoint=Vector2.new(.5,.5);core.Position=UDim2.fromScale(.5,.5);core.Size=UDim2.fromScale(.45,.45);core.Parent=gui
 -- Up close (before you commit a plot): what it is and about what it pays.
 local size=DigCube.DEPOSIT.sizes[dep.size]
 local typical=({3,6,11})[dep.size] or 3
 local worth=typical*DigCube.gemPrice(dep.tier)+(size.heart and size.heart*DigCube.gemPrice(math.min(#DigCube.ORES,dep.tier+1)) or 0)
 local label=Instance.new('BillboardGui');label.Name='DepositLabel';label.Size=UDim2.fromOffset(170,40);label.LightInfluence=0
 label.AlwaysOnTop=false;label.MaxDistance=80;label.StudsOffsetWorldSpace=Vector3.new(0,3.4+dep.size,0);label.Parent=part
 local name=Instance.new('TextLabel');name.BackgroundTransparency=1;name.Size=UDim2.new(1,0,0,22);name.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
 name.TextSize=19;name.TextColor3=color:Lerp(Color3.new(1,1,1),.25);name.TextStrokeTransparency=.35;name.TextStrokeColor3=Color3.fromRGB(14,14,22)
 name.Text=string.upper(ore.name..' '..size.name);name.Parent=label
 local value=Instance.new('TextLabel');value.BackgroundTransparency=1;value.Position=UDim2.fromOffset(0,21);value.Size=UDim2.new(1,0,0,17)
 value.FontFace=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold);value.TextSize=14;value.TextColor3=Color3.fromRGB(140,245,168);value.TextStrokeTransparency=.4
 value.TextStrokeColor3=Color3.fromRGB(14,14,22);value.Text=string.format('about %d gems  ·  ~$%d',typical+(size.heart or 0),worth);value.Parent=label
 part.Parent=workspace.CurrentCamera or workspace
 return {part=part,gui=gui,star=star,core=core,glow=glow,dep=dep,phase=(dep.x*.37+dep.z*.11)%6.28,label=label,name=name,value=value}
end
function Field:stepDeposits(now: number)
 self.markers=self.markers or {}
 local root=self:root()
 if now>=(self.depositAt or 0) then
  self.depositAt=now+.6
  local folder=self.ctx.world:FindFirstChild('DigField')
  local seed=folder and folder:GetAttribute('WorldSeed')
  local want={}
  if type(seed)=='number' and root then
   local at=(root :: any).Position
   for _,c in ipairs(DigCube.chunksNear(at.X,at.Z,DEPOSIT_SEE)) do
    local i,j=c[1],c[2]
    local key=DigCube.chunkKey(i,j)
    local holder=folder:FindFirstChild('C'..key)
    local generation=holder and holder:GetAttribute('Generation') or 1
    local view=self.views[key]
    local cube=view and view.cube and view.generation==generation and view.cube or nil
    for k,dep in ipairs(self:depositsOf(seed,i,j,generation)) do
     local dug=false
     if cube and cube.depositTop and cube.depositTop[k] then
      dug=true
      for _,id in ipairs(cube.depositTop[k]) do
       if not cube.removed[id] and not (cube.fixed and cube.fixed[id]) then dug=false;break end
      end
     end
     if not dug and Vector3.new(dep.x-at.X,0,dep.z-at.Z).Magnitude<=DEPOSIT_SEE then want[key..':'..generation..':'..k]=dep end
    end
   end
  end
  for id,m in pairs(self.markers) do if not want[id] then m.part:Destroy();self.markers[id]=nil end end
  for id,dep in pairs(want) do if not self.markers[id] then self.markers[id]=self:depositMarker(dep) end end
  -- Your plot over a deposit: the HUD says what is down there (MA_PlotDeposit).
  local me=Players.LocalPlayer
  local plot=me and me:GetAttribute('MA_DigPlot')
  local found=nil
  if type(plot)=='string' then
   local x0,z0,x1,z1=string.match(plot,'^([%-%d%.]+),([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)')
   x0,z0,x1,z1=tonumber(x0),tonumber(z0),tonumber(x1),tonumber(z1)
   if x0 and z0 and x1 and z1 then
    for _,dep in pairs(want) do
     if dep.x>=x0 and dep.x<=x1 and dep.z>=z0 and dep.z<=z1 and (not found or dep.size>found.size or (dep.size==found.size and dep.tier>found.tier)) then found=dep end
    end
   end
  end
  local text=found and (DigCube.ORES[found.tier].name..' '..string.lower(DigCube.DEPOSIT.sizes[found.size].name)) or nil
  -- The outcrop is dug first, so what was under the plot when it was thrown
  -- holds for the plot's life.
  if type(plot)~='string' then self.plotSeen=nil
  elseif self.plotSeen and self.plotSeen.plot==plot then text=self.plotSeen.text or text
  else
   self.plotSeen={plot=plot,text=text}
   -- A plot that lands on a deposit chimes (you found something).
   if text and self.ctx.audio then pcall(function() self.ctx.audio:play('gem_reveal',nil,{level=.55,pitch=1.15}) end) end
  end
  if me and me:GetAttribute('MA_PlotDeposit')~=text then me:SetAttribute('MA_PlotDeposit',text) end
 end
 -- A slow turn and a breath; it gives way to the crystals up close.
 local at=root and (root :: any).Position
 local calm=self.ctx.reduced and self.ctx.reduced()
 for _,m in pairs(self.markers) do
  local d=at and Vector3.new(m.dep.x-at.X,0,m.dep.z-at.Z).Magnitude or DEPOSIT_SEE
  local show=math.clamp((d-DEPOSIT_HANDOFF[1])/(DEPOSIT_HANDOFF[2]-DEPOSIT_HANDOFF[1]),0,1)
  local breath=calm and .5 or .5+.5*math.sin(now*1.7+m.phase)
  m.gui.Enabled=show>.01
  m.star.ImageTransparency=1-show*(.55+.4*breath);m.core.ImageTransparency=1-show*(.5+.45*breath)
  m.glow.ImageTransparency=1-show*.35
  -- The label comes in as you walk up (and goes once you are on top of it).
  local near=math.clamp((80-d)/18,0,1)*math.clamp((d-6)/8,0,1)
  m.label.Enabled=near>.01
  m.name.TextTransparency=1-near;m.value.TextTransparency=1-near
  m.name.TextStrokeTransparency=1-near*.65;m.value.TextStrokeTransparency=1-near*.6
  if not calm then m.star.Rotation=(now*9+m.phase*20)%360;m.core.Rotation=-(now*14)%360 end
 end
end
-- The top of the dig rock under a point, in whichever chunk it is (nil off
-- the built chunks). Falling gems (PickupView) and the tether's rope and gem
-- rest on it.
function Field:surfaceY(at: Vector3): number?
 local i,j=DigCube.chunkAt(at.X,at.Z)
 local view=self.views[DigCube.chunkKey(i,j)]
 if view and view.cube then return view:surfaceY(at) end
 return nil
end
-- The biome you stand in, for the HUD's biome title (TacticalHUD.stepBiome):
-- a new one counts once you have been in it half a second, so walking
-- along a border does not flicker.
-- A meteor's rock, coloured (V:meteorCoat): `key` the meteor, `center` and
-- `radius` its rock, `hot` the colour fresh coats start at (nil: none),
-- `alive` false to fade them all. MeteorView calls it every half second.
function Field:meteorRock(key: string,center: Vector3,radius: number,color: Color3,hot: Color3?,alive: boolean)
 local now=os.clock()
 for _,view in pairs(self.views) do
  local cube=view.cube;local o=view.origin
  if cube and o then
   local w=cube.width
   local near=center.X+radius>=o.X and center.X-radius<=o.X+w and center.Z+radius>=o.Z and center.Z-radius<=o.Z+w
   if near or view.meteorCoats then view:meteorCoat(key,center,radius,color,hot,alive and near,now) end
  end
 end
end
-- Every frame (MeteorView): true while any coat is left.
function Field:meteorRockStep(): boolean
 local now=os.clock();local any=false
 for _,view in pairs(self.views) do if view.meteorCoats and view:meteorCoatStep(now) then any=true end end
 return any
end
function Field:stepBiome(root: BasePart?,now: number)
 if not DigCube.GROUND_GRADIENT or not root or now<(self.biomeCheck or 0) then return end
 self.biomeCheck=now+.2
 local folder=self.ctx.world:FindFirstChild('DigField')
 local seed=folder and folder:GetAttribute('WorldSeed')
 if type(seed)~='number' then return end
 DigCube.useBiomes(seed)
 local p=root.Position
 local E=DigCube.FIELD.EXTENT
 if math.abs(p.X)>E or math.abs(p.Z)>E then return end
 -- (Blind playtest, Dec 5: "Meadow ground soft" came up on the station, 700
 -- studs over it, and on the stone landing plot. Only ground you can dig.)
 if DigCube.inSky(p.Y) or DigCube.neverDug(p.X,p.Z) then return end
 local name,tier,color,id=DigCube.biomeInfo(p.X,p.Z)
 if id~=self.biomeSeen then self.biomeSeen=id;self.biomeSince=now end
 local player=Players.LocalPlayer
 if now-self.biomeSince>=.5 and player:GetAttribute('MA_BiomeId')~=id then
  player:SetAttribute('MA_Biome',DigCube.biomeLabel(name));player:SetAttribute('MA_BiomeTier',tier);player:SetAttribute('MA_BiomeColor',color)
  player:SetAttribute('MA_BiomeId',id)
 end
end
-- The pit lamp and shade follow the chunk you stand in; crossing a border
-- hands them over, so the light does not jump.
function Field:stepLamp(now: number)
 local dt=math.clamp(now-(self.lampAt or now),0,.25);self.lampAt=now
 local root=self:root()
 self:stepBiome(root,now)
 local function inside(v: any): boolean
  if not root or not v or not v.cube then return false end
  local l=root.Position-v.origin
  local W=v.cube.width
  return l.X>=-2 and l.X<=W+2 and l.Z>=-2 and l.Z<=W+2
 end
 local cur=self.lampView
 if not inside(cur) then
  for _,v in pairs(self.views) do
   if inside(v) then
    if cur then
     v.pitBase=cur.pitBase;v.pitDepth=cur.pitDepth;v.lamp=cur.lamp
     cur.pitBase=nil;cur.pitDepth=0;cur.lamp=nil
    end
    self.lampView=v;cur=v
    break
   end
  end
 end
 if cur and cur.cube then cur:stepLamp(dt) end
end
-- The view of the chunk a drone digs (DigChunk), else the one under it.
function Field:viewFor(source: Instance,from: Vector3?): any
 local key=source:GetAttribute('DigChunk')
 if type(key)~='string' or key=='' then
  local at=from or source:GetAttribute('Position')
  if typeof(at)~='Vector3' then return nil end
  local i,j=DigCube.chunkAt(at.X,at.Z)
  key=DigCube.chunkKey(i,j)
 end
 local view=self.views[key]
 return view and view.cube and view or nil
end
function Field:droneBeam(source: Instance,from: Vector3,now: number,accent: Color3?)
 local view=self:viewFor(source,from)
 if view then view:droneBeam(source,from,now,accent) end
end
function Field:beamTarget(source: Instance): BasePart?
 local view=self:viewFor(source,nil)
 return view and view:beamTarget(source) or nil
end
-- Tap the rock of any chunk to move the crater there.
function Field:inputEnded(input: InputObject,processed: boolean)
 if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
 local at,position=self.pressAt,self.pressPosition
 self.pressAt=nil
 if processed or not at or not position or os.clock()-at>.45 then return end
 if (Vector2.new(input.Position.X,input.Position.Y)-position).Magnitude>14 then return end
 if os.clock()<self.tapAt+.3 then return end
 local folder=self.ctx.world:FindFirstChild('DigField')
 local camera=workspace.CurrentCamera;if not camera or not folder then return end
 local ray=camera:ViewportPointToRay(position.X,position.Y)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={folder}
 local hit=workspace:Raycast(ray.Origin,ray.Direction*400,params)
 if not hit or not hit.Instance or hit.Instance.Name~='RockBlock' then return end
 self.tapAt=os.clock()
 self.ctx.command:FireServer('DigFocus',{point=hit.Position})
 local i,j=DigCube.chunkAt(hit.Position.X,hit.Position.Z)
 local view=self.views[DigCube.chunkKey(i,j)]
 if view and view.cube then view:puff(hit.Position+hit.Normal*.2,Color3.fromRGB(255,226,160),.6,5) end
end
function Field:destroy()
 if self.aim then self.aim.folder:Destroy();self.aim=nil end
 for _,m in pairs(self.markers or {}) do m.part:Destroy() end;self.markers={}
 for _,c in ipairs(self.connections) do c:Disconnect() end
 self.vac:destroy()
 self.tether:destroy()
 for key,view in pairs(self.views) do view:destroy();self.views[key]=nil end
end

return V
