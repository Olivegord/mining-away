-- Client-only Toolbox audio. Gameplay and reward confirmation stay on the server.
-- Asset names, creators and Creator Store links: docs/review/AUDIO_LIGHTING.md.
local SoundService = game:GetService('SoundService')
local ContentProvider = game:GetService('ContentProvider')
local TweenService = game:GetService('TweenService')
local Debris = game:GetService('Debris')
local Players = game:GetService('Players')
local Http = game:GetService('HttpService')
local MusicDirector = require('./MusicDirector')
-- (DigCube lives inside DigCubeView in the client bundle, after this module:
-- requiring it here stopped the whole client, Dec 3. The client hands its
-- glassAt to the soundscape instead: Client, `soundscape.glassAt`.)
local Soundscape = {}; Soundscape.__index = Soundscape

-- Lofi only (owner, Nov 26: "get some lofi tracks playing and remove the
-- current songs from the song list"). Roblox-licensed music: APM Music's
-- "LOFI HIP HOP" album (Afro Dizzy library, the calm tracks) and DistroKid
-- lofi. Each was loaded in Studio and its length checked on Nov 26.
local TRACKS = {
 SundayInBed={name='Sunday In Bed',id='9047104336'},
 BeachCushions={name='Beach Cushions',id='9047104411'},
 HomeTownEasy={name='Home Town Easy',id='9047104571'},
 Decompression={name='Decompression',id='9047104650'},
 TimeGoesBy={name='Time Goes By',id='9047104919'},
 LightDreamer={name='Light Dreamer',id='9047105702'},
 DownInBrooklyn={name='Down In Brooklyn',id='9047105249'},
 IllShowYa={name="I'll Show Ya",id='9047105000'},
 FloatingOnClouds={name='Floating On Clouds',id='134857517369161'},
 DeskLampGlow={name='Desk Lamp Glow',id='84638374437335'},
 MoonlitNotes={name='Moonlit Notes and Coffee Pots',id='138276578183464'},
 CozyRoom={name='Smooth Beats & Cozy Room',id='112489000993233'},
 SundayMorningKeys={name='Sunday Morning Keys',id='73303361159954'},
}
local PLAYLIST = {}
for key in pairs(TRACKS) do table.insert(PLAYLIST,key) end
table.sort(PLAYLIST)
local FIELD_CONTEXT = {'Amber','Ruby','Quartz','Violet','Diamond'}
local CUES = {
 gem_ready={id='9119816710',volume=.15,pitch=.74,range=38,nearDistance=7,priority=3,attack=.15},
 geode_crack={id='9125869504',volume=.35,duration=.8,pitch=.65,cooldown=.35,range=65,maxVoices=3},
 geode_reject={id='9125871199',volume=.55,duration=1.25,pitch=.48,attack=.005,cooldown=.25,range=85,maxVoices=2},
 geode_windup={id='9114583503',volume=.36,duration=.85,pitch=.58,attack=.04,cooldown=.3,range=75,maxVoices=2},
 geode_break={id='9125871199',volume=.70,duration=2.2,pitch=.62,attack=.005,cooldown=.2,range=100,maxVoices=3,reserved=true},
 click={id='9126066421',volume=.16,duration=1,cooldown=.075,fallback='volume_slider.ogg'},
 sale={id='soft-sale',localSound='rbxasset://sounds/action_jump_land.mp3',volume=.075,duration=.65,pitch=1.05,cooldown=.8,fallback='action_jump_land.mp3'},
 sale_confirm={id='9126066421',volume=.26,duration=.22,pitch=.79,cooldown=.14},
 sale_stone={id='9125869495',volume=.35,duration=.25,pitch=.84,cooldown=.048,maxVoices=4},
 sale_gem={id='9125869138',volume=.40,duration=.28,pitch=1.44,cooldown=.048,maxVoices=4},
 sale_credit={id='9126066421',volume=.19,duration=.19,pitch=1.62,attack=.003,cooldown=.045,maxVoices=4},
 sale_dust_credit={id='9125869138',volume=.16,duration=.24,pitch=1.54,attack=.004,cooldown=.065,maxVoices=4},
 sale_finish={id='91735091370012',volume=.26,duration=.72,pitch=.90,attack=.012,cooldown=.30,maxVoices=2,reserved=true},
 gem_reveal={id='91735091370012',volume=.44,duration=1.1,pitch=1.31,attack=.008,cooldown=.11,range=90,maxVoices=3,reserved=true},
 gem_land={id='9125869138',volume=.48,duration=.49,pitch=1.48,cooldown=.055,range=79,maxVoices=4},
 stone_land={id='9125869495',volume=.36,duration=.29,pitch=.71,cooldown=.06,range=62,maxVoices=3},
 -- Crystal ground (owner, Dec 3: "make glass breaking noises instead of the
 -- rock breaking ones"; DigCube.glassAt). ProSoundEffects "Glass Break 1",
 -- "Glass Breaks 2/7/11" and "Debris Glass 4" (each loaded in Studio,
 -- 2.0-2.8 s): the whole break for a break, only its first sharp crack for a
 -- hit or a landing piece; "Glass Tinks 2/4" for the little clinks.
 glass_break={ids={'9114590269','9114591515','9114592510','9114592102','9114031948'},volume=.5,duration=1.5,attack=.003,cooldown=.065,range=82,maxVoices=4,skipMissing=true},
 glass_crack={ids={'9114590269','9114591515','9114592510','9114592102'},volume=.34,duration=.42,pitch=1.12,attack=.003,cooldown=.06,range=65,maxVoices=4,skipMissing=true},
 glass_tink={ids={'9114619050','9114618921'},volume=.3,duration=.4,pitch=1.05,attack=.003,cooldown=.05,range=55,maxVoices=4,skipMissing=true},
 -- Salt ground (owner, Dec 3: "i really like salt. for the blue areas make
 -- it salt"): dry, grainy crackles, pitched up so they read as crystals
 -- crunching (ProSoundEffects "Bone Cracks 28/6/29": long, dry, grainy;
 -- "Celery Breaks 1": crunchy pops), a pour of grains under a break ("Sand
 -- Silt 2"), and small high scrapes for the chips ("Coral Grinds 4").
 salt_break={ids={'9113546474','9113547940','9113734737'},volume=.5,duration=1.2,pitch=1.15,attack=.003,cooldown=.065,range=82,maxVoices=4,layers={'salt_pour'},skipMissing=true},
 salt_pour={id='9118770617',region={0,1.2},volume=.18,attack=.02,cooldown=.1,range=70,maxVoices=2,skipMissing=true},
 salt_crack={ids={'9113546474','9113547940','9113546532'},volume=.36,duration=.35,pitch=1.25,attack=.003,cooldown=.06,range=65,maxVoices=4,skipMissing=true},
 salt_tink={ids={'9113917773','9118770617'},volume=.26,duration=.35,pitch=1.2,attack=.003,cooldown=.05,range=55,maxVoices=4,skipMissing=true},
 -- Wood ground (owner, Dec 3: "for amber i like wood and sort of deep earthy
 -- noises"): a break is wood giving way ("Wood Break 11", "Splintering
 -- Wood Break Drop Wobble 17", "Wood Crack 2"), a little low, over a heavy
 -- thump into earth ("Cinder Block Impact Falling To Dirt 13"); a hit is a
 -- deep thunk in dirt ("Rock Hit Dirt Impact 14/15/16/20", "Rock Impact
 -- Dirt Hard Muted Thuds 1"); the chips are wood on clay and an axe handle
 -- in dirt ("Dirt Impacts 1/2", "Wood Cracks Multiple Variations 4").
 wood_break={ids={'9120804024','9119510742','9120817198'},volume=.5,duration=1.3,pitch=.9,attack=.003,cooldown=.065,range=82,maxVoices=4,layers={'earth_thud'},skipMissing=true},
 earth_thud={id='9113806729',volume=.38,duration=1.4,pitch=.8,attack=.003,cooldown=.08,range=82,maxVoices=3,skipMissing=true},
 wood_knock={ids={'9118598279','9118598469','9118598470','9118598729','9118616114'},volume=.42,duration=.5,pitch=.85,attack=.003,cooldown=.06,range=65,maxVoices=4,skipMissing=true},
 wood_tink={ids={'9114109300','9114109952','9120826936'},volume=.28,duration=.4,attack=.003,cooldown=.05,range=55,maxVoices=4,skipMissing=true},
 rubble_gulp={id='9125869138',volume=.15,duration=.2,pitch=1.25,attack=.003,cooldown=.028,range=40,maxVoices=5},
 rubble_pile={id='9126066421',volume=.2,duration=.24,pitch=1.35,attack=.003,cooldown=.08,range=40,maxVoices=3},
 -- The vacuum and the plot flag (owner, Nov 24: "get sounds online ... all
 -- of these events should use subtle round and textured sounds (no 8 bit
 -- dings or zaps or sharp claps)"). Creator Store sounds, mostly Roblox's
 -- licensed ProSoundEffects library; long recordings play a slice (region).
 vac_on={id='3620188097',volume=.5,duration=1,attack=.01,cooldown=.3,naturalTail=true,skipMissing=true}, -- "Vacuum_Start"
 -- The running vacuum (owner, Nov 24: "it should have a nice looping sound,
 -- and not randomly pause"). The old "Vacuum Cleaner 2" bed swung 2x in level
 -- with its sucking noises (measured with an AudioAnalyzer); "Hair Dryer 1
 -- (SFX)" is a smooth airflow, flat within about 10% from 1.5 to 24.5 s, so
 -- the loop is its 3-23 s stretch. "Dustbuster 1 (SFX)" (flat 1-10 s) is the
 -- whine that comes in as the vacuum works up to full power. hold: a loop
 -- survives a frame hitch of that long (others stop after .3 s), and top
 -- priority keeps drone motors from evicting it.
 vac_loop={id='9114743032',region={3,23},volume=.26,attack=.12,cooldown=.1,range=70,nearDistance=22,priority=9,hold=1.5,skipMissing=true},
 vac_turbo={id='9114207795',region={2,10},volume=.11,attack=.12,cooldown=.1,range=60,nearDistance=22,priority=8,hold=1.5,skipMissing=true},
 -- The javelin throw: "Whoosh Heavy Punches 1 (SFX)" on release, "Air
 -- Whoosh Heavy Bys And Impacts 1 (SFX)" (its fly-by swell) in flight and
 -- "Pole Plant 4 (SFX)" (a pole stabbed into snow) as it sticks in.
 jav_whoosh={id='9120728815',volume=.42,attack=.003,cooldown=.2,range=60,naturalTail=true,duration=.67,skipMissing=true},
 jav_fly={id='9113077334',region={.35,1.75},volume=.26,attack=.02,cooldown=.3,range=90,skipMissing=true,duration=1.4},
 -- A gem popping into the vacuum: "Suction Pop 2 / 1 (SFX)".
 gem_pop={ids={'9119669295','9119669224'},volume=.6,attack=.002,cooldown=.08,range=70,naturalTail=true,duration=.6,skipMissing=true},
 jav_stick={id='9117738493',volume=.62,attack=.002,cooldown=.15,range=80,naturalTail=true,duration=1.3,skipMissing=true},
 -- Weather (WeatherView, Nov 24), all ProSoundEffects: the storm bed is
 -- "Plasma Trails Constant Airy Whooshing Windy 2", the ion bed "Spiraling
 -- Wind Data Tunnel Travelling 1", thunder "Thunder Distant Boom Thud Rapid
 -- Hits 20/21/15", a strike "Lightning Flashes Quick Electrical Bursts 36/32".
 -- The nature bed under the lofi (WeatherView:stepNature, cozy polish Nov
 -- 26), ProSoundEffects loops: "Neighborhood Birds 1" (light morning
 -- twitter and chirps) by day, "Crickets Canyon 1" (constant chirping and a
 -- breeze) at night. A room tone, not a feature. These loops are quiet
 -- recordings (PlaybackLoudness, which ignores Volume, measured in Play on
 -- Nov 26: birds 3.4, crickets 2.1, against the storm bed wx_wind 35, the
 -- vacuum 45 and a lofi track ~290), so they play near unity gain: about
 -- 4 effective, a few dB under the storm wind (35 x .3) and well under the
 -- music (x .27). At .1 they would have been inaudible.
 amb_birds={id='9112835056',volume=1.2,attack=.8,cooldown=.1,range=400,nearDistance=400,priority=5,hold=1.5,skipMissing=true},
 amb_crickets={id='9112764040',volume=1.6,attack=.8,cooldown=.1,range=400,nearDistance=400,priority=5,hold=1.5,skipMissing=true},
 wx_wind={id='9125742262',region={2,31},volume=.3,attack=.5,cooldown=.1,range=400,nearDistance=400,priority=6,hold=1.5,skipMissing=true},
 -- (Dec 9: rain, a light continuous drizzle loop, Pro Sound Effects via the Creator Store.)
 wx_rain={id='9112852668',region={1,35},volume=.22,attack=1.5,cooldown=.1,range=400,nearDistance=400,priority=6,hold=2.5,skipMissing=true},
 wx_ion={id='9119462099',region={1,17},volume=.16,attack=.5,cooldown=.1,range=400,nearDistance=400,priority=6,hold=1.5,skipMissing=true},
 wx_thunder={ids={'9120018172','9120018216','9120018050'},volume=.32,pitch=.9,attack=.02,cooldown=1.5,naturalTail=true,duration=5,maxVoices=2,skipMissing=true},
 wx_strike={ids={'9116274415','9116277954'},volume=.5,attack=.003,cooldown=.15,range=240,nearDistance=30,naturalTail=true,duration=2.2,maxVoices=3,skipMissing=true},
 -- Nov 24 (later): scale and danger. Near thunder is "Artillery Distant 2"
 -- (deep booms); a rock on the shelter dome is "Deep Impacts 7" with an
 -- electric snap; rocks fly by with "Air Whoosh Heavy Bys" and land with the
 -- dig's rock impacts.
 wx_thunder_near={id='9113169432',volume=.62,attack=.01,cooldown=1,naturalTail=true,duration=6.8,maxVoices=2,skipMissing=true},
 wx_dome_thud={id='9114036511',volume=.6,pitch=.8,attack=.003,cooldown=.08,range=260,nearDistance=40,naturalTail=true,duration=2.2,maxVoices=4,layers={'wx_dome_zap'},skipMissing=true},
 wx_dome_zap={id='9126066421',volume=.28,pitch=1.1,duration=.5,attack=.003,cooldown=.08,range=200,nearDistance=40,maxVoices=3,skipMissing=true},
 wx_dome_pass={id='9126066421',volume=.42,pitch=.55,duration=1.2,attack=.02,cooldown=.5,skipMissing=true},
 wx_rock_fly={id='9113077334',region={.35,1.2},volume=.5,attack=.01,cooldown=.15,range=40,nearDistance=8,maxVoices=3,skipMissing=true,duration=.85},
 wx_rock_land={ids={'9118634451','9125871199'},region={0,.6},volume=.45,attack=.003,cooldown=.06,range=120,nearDistance=20,maxVoices=4,skipMissing=true,duration=.6},
 wx_rock_hit={id='9114036511',volume=.75,pitch=1.05,attack=.002,cooldown=.2,naturalTail=true,duration=2.2,maxVoices=2,skipMissing=true},
 wx_arm={id='9126066421',volume=.16,pitch=.5,duration=1.2,attack=.2,cooldown=.2,range=120,maxVoices=3,skipMissing=true},
 vac_off={id='9116984708',region={0,1.8},volume=.42,attack=.01,cooldown=.3,skipMissing=true,duration=1.8}, -- "Motor Wind- Down 7 (SFX)"
 flag_charge={id='9113819190',volume=.35,attack=.01,cooldown=.2,naturalTail=true,duration=.63,skipMissing=true}, -- "Cloth Flap 1 (SFX)"
 flag_throw={id='9114461101',region={0,.9},volume=.45,attack=.005,cooldown=.2,range=60,layers={'flag_swish'},skipMissing=true,duration=0.9}, -- "Flag Flap 1 (SFX)"
 flag_swish={id='12222200',volume=.3,pitch=.8,attack=.005,cooldown=.2,naturalTail=true,duration=.2,range=60,skipMissing=true}, -- "swoosh.wav" (Roblox), pitched down
 flag_land={ids={'9118598279','9118598469'},volume=.55,attack=.003,cooldown=.15,range=70,naturalTail=true,duration=.43,layers={'flag_dirt'},skipMissing=true}, -- "Rock Hit Dirt Impact 14/15 (SFX)"
 flag_dirt={id='9114109952',volume=.35,attack=.005,cooldown=.15,range=70,naturalTail=true,duration=1.26,skipMissing=true}, -- "Dirt Impacts 2 (SFX)"
 flag_settle={id='9119120449',region={0,1.1},volume=.22,attack=.02,cooldown=.3,range=60,skipMissing=true,duration=1.1}, -- "Shovel Dirt 1 (SFX)"
 plot_reveal={id='9125879362',volume=.45,pitch=.85,attack=.01,cooldown=.3,range=90,naturalTail=true,duration=1.07,layers={'plot_reveal_dirt'},skipMissing=true}, -- "Rock Scrape Deep Clunky Slides Rumbling Thun (SFX)", lowered
 -- The shovel (owner, Nov 26: digging was "a horrible grating experience"):
 -- the two shovel-in-dirt recordings, the start of each (a bite), and the
 -- fuller throw for the break.
 shovel_bite={ids={'9119120449','9114083394'},region={0,.55},volume=.34,attack=.008,cooldown=.1,range=60,maxVoices=3,skipMissing=true,duration=.55},
 -- The pickaxe's blow (owner, Dec 6: "handheld mining needs a new sound"): it
 -- was the shovel-in-dirt bite. Now a pick on rock: "Rock Hit Dirt Impact
 -- 14/15" (the javelin's landing, dry and short) with the ring of steel over
 -- it ("tool_pipe"'s recordings, the first instant, pitched well up).
 pick_strike={ids={'9118598279','9118598469'},volume=.5,attack=.002,cooldown=.08,range=60,maxVoices=3,naturalTail=true,duration=.43,layers={'pick_ring'},skipMissing=true},
 pick_ring={ids={'9113500863','9113500510','9113500760'},region={0,.3},volume=.13,pitch=1.9,attack=.002,cooldown=.08,range=50,maxVoices=3,duration=.3,skipMissing=true},
 shovel_break={id='9114083394',region={0,1.1},volume=.42,attack=.01,cooldown=.2,range=80,skipMissing=true,duration=1.1,layers={'flag_dirt'}},
 plot_reveal_dirt={id='9114083394',region={0,1.3},volume=.2,attack=.03,cooldown=.3,range=90,skipMissing=true,duration=1.3}, -- "Dirt Dig Dirt Throws From Shovel 2 (SFX)"
 -- Rock going into the vacuum, and gravel clinks (owner, Nov 24: "the rocks
 -- themselves entering the backpack need sounds, and there should be gravel
 -- clinking noises for both walking through and sucking rocks").
 -- ProSoundEffects "Rock Impacts Throwing Stones At A Big Rock 6/1" (the
 -- first impact) and "Pebbles Movement 3/6".
 rubble_in={ids={'9118634451','9125871199'},region={0,.45},volume=.3,attack=.003,cooldown=.035,range=50,maxVoices=4,skipMissing=true,duration=.45},
 -- The vacuum streak's bonus filling the bag (owner, Dec 6: "fire particles
 -- fill it up really fast with a fire sound"): "Fire Whoosh 15 (SFX)" and
 -- "Fire Whoosh 2 (SFX)", short torch bursts with an air hiss.
 streak_fire={ids={'9114446852','9114446183'},volume=.38,attack=.004,cooldown=.25,naturalTail=true,duration=.9,skipMissing=true},
 -- The vacuum streak's climbing tink (DigVacuum LADDER): the crystal tink, clean, a semitone up a piece.
 vac_tink={id='9125869138',volume=.2,duration=.3,pitch=1.25,attack=.003,cooldown=.05,range=50,maxVoices=4,fallback='volume_slider.ogg'},
 gravel_clink={ids={'9117268552','9117267146'},volume=.26,attack=.004,cooldown=.06,range=50,maxVoices=3,naturalTail=true,duration=.7,skipMissing=true},
 -- Wading through rubble (owner, Nov 24: "make wading through the gravel
 -- chunks have a gravel sound you find"): free Creator Store gravel steps
 -- ("gravel_walk1-4"), one picked at random per step.
 gravel_step={ids={'108156337638491','135358247451382','100803250447550','72126724696774'},volume=.4,duration=.6,pitch=1,attack=.004,cooldown=.12,range=40,maxVoices=3,fallback='action_footsteps_plastic.mp3'},
 pickup={id='soft-pickup',localSound='rbxasset://sounds/volume_slider.ogg',volume=.11,duration=.3,pitch=1.2,cooldown=.09,fallback='volume_slider.ogg'},
 crystal_electric={id='9126066421',volume=.10,duration=.13,pitch=1.6,cooldown=.08,range=42,maxVoices=2},
 crystal_snap={ids={'9125869504','9125869495','9125869138'},volume=.22,duration=.24,pitch=1.12,cooldown=.07,range=60,maxVoices=3,fallback='action_jump_land.mp3'},
 prism_fire={id='9118612324',volume=.65,duration=1.05,pitch=.72,attack=.012,cooldown=.14,range=110,maxVoices=2,reserved=true,fallback='action_jump_land.mp3'},
 prism_blast={id='9125871199',volume=.73,duration=1.1,pitch=.57,attack=.009,cooldown=.055,range=110,maxVoices=4,reserved=true,fallback='impact_explosion_03.mp3'},
 prism_sustain={id='9118614717',loopFallback='139131445232833',volume=.43,pitch=.72,range=118,nearDistance=23,priority=7,reserved=true,softLaser=true},
 prism_charge={id='9119816710',volume=.33,duration=2.1,pitch=.83,cooldown=.1,range=80,priority=4,fallback='volume_slider.ogg'},
 crystal_chip={id='9125869138',volume=.077,duration=.18,pitch=1.40,cooldown=.08,range=48,maxVoices=2},
 crystal_split={id='7158347304',volume=.54,duration=.71,pitch=1.04,attack=.007,cooldown=.105,range=72,maxVoices=3,fallback='action_jump_land.mp3'},
 crystal_impact={id='9125869495',volume=.38,duration=.43,pitch=.63,attack=.007,cooldown=.15,range=62,maxVoices=2,fallback='action_jump_land.mp3'},
 crystal_release_tink={id='9125869138',volume=.30,duration=.29,pitch=1.56,attack=.004,cooldown=.09,range=58,maxVoices=2,fallback='volume_slider.ogg'},
 crystal_fall_tink={id='9125869138',volume=.26,duration=.31,pitch=1.41,attack=.004,cooldown=.065,range=56,maxVoices=3,fallback='volume_slider.ogg'},
 rock_clack={ids={'9125869504','9125869495','9125869138'},volume=.23,duration=.48,pitch=1.05,cooldown=.065,range=65,maxVoices=4,fallback='action_jump_land.mp3'},
 pack_land={id='9125869495',volume=.21,duration=.55,pitch=.8,cooldown=.14,range=34,fallback='action_jump_land.mp3'},
 pack_step={id='9126066421',volume=.16,duration=.38,pitch=1.1,cooldown=.09,range=30,fallback='volume_slider.ogg'},
 pack_open={id='91735091370012',volume=.22,duration=1.65,pitch=1.08,cooldown=.18,range=42,fallback='volume_slider.ogg'},
 upgrade={id='91735091370012',pitch=.8,volume=.12,duration=4,cooldown=.45,fallback='volume_slider.ogg'},
 prestige={id='91735091370012',volume=.16,duration=4,pitch=.85,cooldown=2,fallback='volume_slider.ogg'},
 cutting={id='9118614717',volume=.045,duration=.6,pitch=.72,cooldown=.22,fallback='action_jump_land.mp3'},
 orbital={id='9118612324',volume=.16,duration=1.1,pitch=.65,cooldown=.25,fallback='action_jump_land.mp3'},
 mining={id='9125871199',volume=.22,duration=2,cooldown=.16,fallback='action_jump_land.mp3'},
 hit={id='9125871199',volume=.15,duration=2,cooldown=.12,fallback='action_jump_land.mp3'},
 death={id='9125871199',volume=.32,duration=2,pitch=.75,cooldown=.2,fallback='impact_explosion_03.mp3'},
 wake={id='9126066421',volume=.3,duration=1,pitch=.65,cooldown=.5,fallback='action_get_up.mp3'},
 ignite={id='9126066421',volume=.27,duration=1,pitch=1.2,cooldown=.25,fallback='action_get_up.mp3'},
 impact={id='9125871199',volume=.45,duration=2,pitch=.7,cooldown=.15,fallback='impact_explosion_03.mp3'},
 breaker_contact={id='9125869495',volume=.46,duration=.7,pitch=.68,cooldown=.12,range=85,maxVoices=4,fallback='action_jump_land.mp3'},
 breaker_fracture={id='9125869138',volume=.35,duration=1.1,pitch=1.05,cooldown=.12,range=85,maxVoices=4,fallback='action_jump_land.mp3'},
 rubble={ids={'9125869504','9125869495','9125869138'},volume=.32,duration=1.2,pitch=1.12,cooldown=.055,range=75,maxVoices=4,fallback='action_jump_land.mp3'},
 tool_pipe={ids={'9113500863','9113500510','9113500760'},volume=.42,duration=1.2,pitch=.94,cooldown=.1,range=68,fallback='action_jump_land.mp3'},
 tool_slice={id='9125869138',volume=.36,duration=.72,pitch=1.4,cooldown=.1,range=68,fallback='action_jump_land.mp3'},
 tool_sizzle={id='9118614717',volume=.24,duration=1.45,pitch=.94,cooldown=.1,range=58,fallback='action_jump_land.mp3'},
 tool_stick={id='9126066421',volume=.19,duration=.4,pitch=1.36,cooldown=.1,range=50,fallback='volume_slider.ogg'},
 tool_throw={id='9118941667',volume=.2,duration=.5,pitch=.85,cooldown=.1,range=64,fallback='action_jump_land.mp3'},
 tool_windup={id='9114583503',volume=.15,duration=.52,pitch=1.3,cooldown=.12,range=54,fallback='action_jump_land.mp3'},
 metal_land={id='9125871199',volume=.22,duration=1,pitch=.78,cooldown=.08,fallback='action_jump_land.mp3'},
 ramiel_latch={id='9125871199',volume=.43,duration=.56,pitch=.72,attack=.008,cooldown=.05,nearDistance=22,range=105,maxVoices=4,fallback='action_jump_land.mp3'},
 charge={id='139131445232833',volume=.12,duration=3.05,pitch=.74,cooldown=.1,range=65,priority=3,softLaser=true},
 breaker_charge={id='9114583503',volume=.28,duration=5,pitch=.7,cooldown=.1,range=80,priority=4},
 repair_charge={id='9119816710',volume=.2,duration=3,pitch=1.4,cooldown=.1,range=65,priority=3},
 grow_charge={id='9118941971',volume=.22,duration=1,pitch=.8,cooldown=.1,range=65,priority=2},
 orbital_charge={id='9119816710',volume=.3,duration=3,pitch=.65,cooldown=.1,range=95,priority=4},
 swarm_charge={id='9114583503',volume=.24,duration=5,pitch=1.3,cooldown=.1,range=75,priority=3},
 combat_charge={id='9119816710',volume=.25,duration=3,pitch=.9,cooldown=.1,range=80,priority=4},
 flight={id='9118941667',volume=.18,duration=1,pitch=.85,cooldown=.1,range=60,priority=1},
 cutting_hum={id='9118614717',volume=.13,duration=3,pitch=.70,cooldown=.1,range=80,priority=2,softLaser=true},
 orbital_hum={id='9118612324',volume=.27,duration=3,pitch=.6,cooldown=.1,range=95,priority=4},
 healing={id='9118941971',volume=.14,duration=1,pitch=1.45,cooldown=.1,range=65,priority=2},
 transfer={id='9118941667',volume=.17,duration=1,pitch=1.25,cooldown=.1,range=60,priority=2},
 laser_start={id='139620337204036',volume=.115,duration=.85,pitch=.76,cooldown=.25,range=65,maxVoices=2,softLaser=true,attack=.07},
 laser_stop={id='9118941971',volume=.06,duration=.45,pitch=.65,cooldown=.12,fallback='volume_slider.ogg',softLaser=true,attack=.06},
 dive={id='9118941667',volume=.21,duration=.55,pitch=.65,cooldown=.1,fallback='action_get_up.mp3'},
 heal={id='91735091370012',volume=.12,duration=.8,pitch=1.4,cooldown=.15,fallback='volume_slider.ogg'},
 plant={id='91735091370012',volume=.15,duration=.9,pitch=.85,cooldown=.18,fallback='volume_slider.ogg'},
 claw_snap={id='9126066421',volume=.24,duration=.29,pitch=1.29,cooldown=.08,instant=true,fallback='action_get_up.mp3'},
 parcel_latch={id='9126066421',volume=.18,duration=.5,pitch=.8,cooldown=.1,fallback='action_get_up.mp3'},
 unload={id='9118941971',volume=.15,duration=.55,pitch=.9,cooldown=.15,fallback='action_jump_land.mp3'},
 courier_sale={id='91735091370012',volume=.1,duration=.8,pitch=1.15,cooldown=.2,fallback='volume_slider.ogg'},
 counter_settle={id='9125869495',volume=.14,duration=.38,pitch=.88,cooldown=.2,range=34,maxVoices=2,fallback='action_jump_land.mp3'},
 swarm_launch={id='9118941667',volume=.16,duration=.65,pitch=1.3,cooldown=.2,fallback='action_get_up.mp3'},
 scrap_tap={id='9113500510',volume=.11,duration=.18,pitch=1.46,attack=.006,cooldown=.085,range=29,maxVoices=2,fallback='volume_slider.ogg'},
 shot={id='9126066421',volume=.19,duration=.45,pitch=1.5,cooldown=.065,fallback='action_get_up.mp3'},
 needle_fire={id='9113500510',volume=.21,duration=.20,pitch=1.46,attack=.008,cooldown=.07,range=54,maxVoices=3,fallback='volume_slider.ogg'},
 needle_cock={id='9126066421',volume=.096,duration=.13,pitch=1.47,attack=.012,cooldown=.14,range=38,maxVoices=2,fallback='volume_slider.ogg'},
 needle_hit={ids={'9125869504','9125869138'},volume=.29,duration=.26,pitch=1.32,attack=.008,cooldown=.075,range=59,maxVoices=3,fallback='action_jump_land.mp3'},
 coil_load={id='9119816710',volume=.18,duration=.57,pitch=1.12,attack=.035,cooldown=.16,range=51,maxVoices=2,fallback='volume_slider.ogg'},
 coil_fire={id='9118941667',volume=.28,duration=.36,pitch=.79,attack=.012,cooldown=.13,range=65,maxVoices=3,fallback='action_get_up.mp3'},
 coil_hit={id='9125869495',volume=.47,duration=.49,pitch=.69,attack=.009,cooldown=.13,range=74,maxVoices=3,fallback='impact_explosion_03.mp3'},
 ore_land={id='9125869495',volume=.86,duration=.47,pitch=1.08,instant=true,cooldown=.025,
  nearDistance=34,range=92,maxVoices=5,reserved=true,fallback='action_jump_land.mp3'},
 shield={id='9126066421',volume=.13,duration=.55,pitch=.6,cooldown=.12,fallback='action_jump_land.mp3'},
 reprint={id='91735091370012',volume=.15,duration=.9,pitch=.95,cooldown=.2,fallback='volume_slider.ogg'},
 resonance={id='91735091370012',volume=.12,duration=.8,pitch=.65,cooldown=.14,fallback='volume_slider.ogg'},
 command={id='9126066421',volume=.12,duration=.5,pitch=1.12,cooldown=.12,fallback='volume_slider.ogg'},
 denied={id='9118941971',volume=.1,duration=.4,pitch=.65,cooldown=.25,fallback='volume_slider.ogg'},
 full={id='9126066421',volume=.12,duration=.6,pitch=.7,cooldown=2,fallback='volume_slider.ogg'},
 -- Drone beeps (owner, Nov 26: "give them like cute little beeping sounds.
 -- make sure this arent random, and play when they are assigned, going to
 -- sleep, etc."): one clean tone, "Nasa Transmission Beep 2 (SFX)"
 -- (ProSoundEffects), pitched down into soft notes. exact: no pitch spread,
 -- so every melody (Soundscape:beeps) is the same each time.
 -- (Nov 29 later: "i cannot hear the cute drone beeps. fix this". They were
 -- .15 loud, fading out 50 ms in (a .15 s cue minus the .22 s tail), and
 -- dropped whenever the busy mix had 22 voices. Now louder, held to the
 -- end of each note, carrying farther, and allowed into the reserved voices.)
 beep={id='9117060349',volume=.5,duration=.2,naturalTail=true,attack=.006,cooldown=0,range=90,nearDistance=30,maxVoices=10,exact=true,skipMissing=true,reserved=true},
}
-- Owner-provided WAVs, cuts and measurements: assets/audio/downloads/manifest.json.
-- Completed Roblox upload receipts, owned by this experience's creator.
local DOWNLOADS = {rock='96292866549392',laser='88808719170718',ball='136064510893795',
 synth='116172612398887',boom='73460664261612'}
local ROCK_CUTS = {
 small={{start=0,duration=1.735},{start=1.985,duration=1.155},{start=3.390,duration=1.665}},
 medium={{start=5.305,duration=1.415},{start=6.970,duration=2.605},{start=9.825,duration=2.525}},
 large={{start=12.600,duration=1.949583},{start=14.799583,duration=1.885}},
}
if DOWNLOADS.rock then
 CUES.crystal_split={id=DOWNLOADS.rock,volume=1.55,duration=2.7,pitch=1,attack=.003,
  cooldown=.065,range=82,maxVoices=5,rockCuts=true,naturalTail=true,fallback='action_jump_land.mp3'}
end
CUES.sale_stone=table.clone(CUES.crystal_split)
CUES.sale_stone.volume=.95;CUES.sale_stone.maxVoices=3;CUES.sale_stone.reserved=true
CUES.sale_gem.duration=.60;CUES.sale_gem.attack=.003
CUES.sale_credit.duration=.38;CUES.sale_dust_credit.duration=.45
if DOWNLOADS.laser then
 CUES.laser_start={id=DOWNLOADS.laser,volume=.44,duration=.821521,pitch=1,attack=.006,
  cooldown=.16,range=65,maxVoices=3,naturalTail=true,fallback='volume_slider.ogg'}
end
CUES.ballcaster_charge={id=CUES.coil_load.id,volume=.29,duration=.55,pitch=.94,attack=.035,
 cooldown=.12,range=65,maxVoices=3,fallback='volume_slider.ogg'}
CUES.ballcaster_impact={id=CUES.coil_hit.id,volume=.71,duration=.47,pitch=.60,attack=.004,
 cooldown=.105,nearDistance=23,range=82,maxVoices=4,reserved=true,fallback='impact_explosion_03.mp3'}
CUES.ballcaster_fire=table.clone(CUES.coil_fire)
if DOWNLOADS.ball then
 CUES.ballcaster_fire={id=DOWNLOADS.ball,volume=.47,duration=3.642857,pitch=1,attack=.006,
  cooldown=.13,range=74,maxVoices=3,naturalTail=true,fallback='action_get_up.mp3'}
end
-- Keep the existing Ramiel base intact and leave Nomad's prism_blast untouched.
CUES.ramiel_blast=table.clone(CUES.prism_blast)
-- Meteors (MeteorView; Dec 6, owner: "some new sounds"). ProSoundEffects
-- clips in Roblox's licensed library: the glint is the crystal tink lifted
-- high; the fall the heavy air whoosh, lower; the landing "Deep Hits Big
-- Reverberant Booms Rumbling Tail 2" with "Avalanche Crashing 4" under it;
-- a Comet's hanging chunks sizzle ("Electric Arcing 2") and a Nebula's
-- ring hisses ("Fireworks Hiss 2").
CUES.meteor_glint={id='9125869138',volume=.26,duration=.29,pitch=2.3,attack=.004,cooldown=.2,range=1e5,maxVoices=2,skipMissing=true}
CUES.meteor_fall={id='9113077334',region={.35,1.75},volume=.62,pitch=.62,attack=.02,cooldown=.5,range=700,duration=1.4,maxVoices=2,skipMissing=true}
CUES.meteor_boom={id='9125484367',volume=.95,attack=.003,cooldown=.4,range=900,nearDistance=60,naturalTail=true,duration=5.1,maxVoices=2,layers={'meteor_debris'},skipMissing=true,reserved=true}
CUES.meteor_debris={id='9113217346',volume=.5,attack=.01,cooldown=.4,range=300,naturalTail=true,duration=2.8,maxVoices=2,skipMissing=true}
CUES.meteor_sizzle={id='9114237966',volume=.34,attack=.05,range=110,skipMissing=true,hold=.4}
CUES.meteor_hiss={id='9112780743',volume=.26,attack=.08,range=90,skipMissing=true,hold=.4}
if DOWNLOADS.synth and DOWNLOADS.boom then
 CUES.synth_explosion={id=DOWNLOADS.synth,volume=.40,duration=6.741562,pitch=1,attack=.006,
  cooldown=.16,nearDistance=22,range=120,maxVoices=3,reserved=true,naturalTail=true,skipMissing=true}
 CUES.cinematic_boom={id=DOWNLOADS.boom,volume=.46,duration=2.070333,pitch=1,attack=.004,
  cooldown=.16,nearDistance=22,range=120,maxVoices=3,reserved=true,naturalTail=true,skipMissing=true}
 CUES.ramiel_blast.layers={'synth_explosion','cinematic_boom'}
 CUES.orbital.layers={'synth_explosion','cinematic_boom'}
end
local function fade(object,duration,volume)
 local tween=TweenService:Create(object,TweenInfo.new(duration,Enum.EasingStyle.Sine),{Volume=volume})
 tween:Play();return tween
end
local function group(parent,name,volume)
 local value=Instance.new('SoundGroup');value.Name=name;value.Volume=volume;value.Parent=parent;return value
end
function Soundscape.new(effectParent)
 local folder=Instance.new('SoundGroup');folder.Name='DroneBlowerSoundscape';folder.Volume=1;folder.Parent=SoundService
 -- (Music starts off: owner, Nov 30, "make music muted by default and you
 -- press the button to turn them on". The sound button turns it on.)
 local self=setmetatable({folder=folder,effectParent=effectParent,bank={},cooldowns={},
  voices=0,closed=false,musicMuted=true,effectsMuted=false,combat=false,menu=false,
  loops={},loopCount=0,active={},cueVoices={},droneStates={},
  nextMusicSample=0,nextMusicCheck=0,musicRetryAt=0,lastMusicVolume=-1,random=Random.new()},Soundscape)
 -- A shuffled lofi playlist that starts right away and keeps going.
 self.musicDirector=MusicDirector.new(Random.new(),os.clock(),PLAYLIST)
 self.musicGroup=group(folder,'Music',0)
 local music=Instance.new('Sound');music.Name='BackgroundMusic';music.Volume=0
 music.Looped=false;music.SoundGroup=self.musicGroup;music.Parent=folder
 self.music=music
 music.Ended:Connect(function()
  if self.closed or not self.current then return end
  self.current=nil
  self.musicDirector:finished(os.clock())
 end)
 self.effectsGroup=group(folder,'Actions',1)
 self.crystalGroup=group(folder,'OriginalCrystals',1)
 local eq=Instance.new('EqualizerSoundEffect');eq.Name='GentleActionMix';eq.LowGain=0;eq.MidGain=0;eq.HighGain=-3;eq.Parent=self.effectsGroup
 local compressor=Instance.new('CompressorSoundEffect');compressor.Name='ActionPeakControl'
 compressor.Threshold=-8;compressor.Ratio=3;compressor.Attack=.1;compressor.Release=.18;compressor.GainMakeup=0;compressor.Parent=self.effectsGroup
 self.listenerType,self.listenerObject=SoundService:GetListener()
 -- A replacement controller inherits the baseline camera listener rather than
 -- restoring a previous controller's ownership after that controller closes.
 if SoundService:GetAttribute('DroneBlowerListenerOwner') then self.listenerType=Enum.ListenerType.Camera;self.listenerObject=nil end
 self.listenerToken=Http:GenerateGUID(false)
 self:_listenerStep()
 local preload={}
 -- Reuse one loaded template per asset, even when several cues share a clip.
 for _,cue in pairs(CUES) do for _,id in ipairs(cue.ids or {cue.id}) do if not self.bank[id] then
  local sound=Instance.new('Sound');sound.Name='Toolbox_'..id;sound.SoundId=cue.localSound or 'rbxassetid://'..id
  sound.Volume=0;sound.SoundGroup=self.effectsGroup;sound.Parent=folder
  self.bank[id]=sound;table.insert(preload,sound)
 end end end
 for _,sound in ipairs(preload) do task.spawn(function()
  local ok,err=pcall(function()
   ContentProvider:PreloadAsync({sound},function(_,status)
    if not self.closed and status==Enum.AssetFetchStatus.Failure then
     warn('[Drone Blower audio] Could not load '..sound.Name..' ('..sound.SoundId..'); skipping or using a local fallback.')
    end
   end)
  end)
  if not ok and not self.closed then warn('[Drone Blower audio] '..tostring(err)) end
 end) end
 -- No audio download blocks the HUD, player input or drone rendering.
 task.spawn(function()
  while not self.closed do self:_musicStep();self:update();task.wait(.1) end
 end)
 return self
end
function Soundscape:observeMining(world,root,drones,resourceIndex,owner,serverNow)
 local now=os.clock()
 if now<self.nextMusicSample then return end
 self.nextMusicSample=now+1
 local context,fieldId
 local map=world:FindFirstChild('Map')
 local run=map and map:FindFirstChild('CrystalRun')
 local fields=world:FindFirstChild('Fields')
 local classic=fields and fields:FindFirstChild('CrystalRun')
 for _,route in ipairs(run and {run,classic} or {}) do
  if not root or fieldId then break end
  for _,model in ipairs(route:GetChildren()) do
   local bed=model:FindFirstChild('Field')
   if bed and bed:IsA('BasePart') then
    local field=FIELD_CONTEXT[bed:GetAttribute('CrystalZone')]
    local offset=bed.CFrame:PointToObjectSpace(root.Position)
    if field and math.abs(offset.X)<=bed.Size.X*.5 and math.abs(offset.Z)<=bed.Size.Z*.5
     and math.abs(offset.Y)<=bed.Size.Y*.5+12 then
     context=field;fieldId=bed:GetAttribute('FieldId')
     break
    end
   end
  end
 end
 local working=false
 if fieldId then
  for drone in pairs(drones) do
   local state=drone:GetAttribute('State')
   if (state=='Mine' or state=='Warmup' or state=='SpecialMine' or state=='BreakerDive')
    and drone:GetAttribute('Owner')==owner and not drone:GetAttribute('WorkPaused')
    and not drone:GetAttribute('MotionPaused') and AudioFeedback.fresh(drone:GetAttribute('SnapshotAt'),serverNow) then
    local target=resourceIndex[tostring(drone:GetAttribute('TargetId') or '')]
    if target and target.source:GetAttribute('FieldId')==fieldId then working=true;break end
   end
  end
 end
 self.musicDirector:observe(now,context,working)
end
function Soundscape:observeSale(receipt)
 self.musicDirector:sale(os.clock(),receipt)
end
function Soundscape:_musicStep()
 if self.closed or self.musicMuted or self.current then return end
 local now=os.clock()
 if now<self.nextMusicCheck or now<self.musicRetryAt then return end
 self.nextMusicCheck=now+.5
 local context=not self.combat and not self.menu and self.musicDirector:eligible(now)
 local track=context and TRACKS[context]
 if not track then self.pendingTrack=nil;return end
 local music=self.music
 if self.pendingTrack~=track then
  self.pendingTrack=track;self.musicLoadDeadline=now+20
  music.Name=track.name;music.SoundId='rbxassetid://'..track.id
  if not music.IsLoaded then
   task.spawn(function() pcall(ContentProvider.PreloadAsync,ContentProvider,{music}) end)
  end
  return
 end
 if not music.IsLoaded then
  -- A song that will not load is skipped; the next one in the bag plays.
  if now>=self.musicLoadDeadline then self.pendingTrack=nil;self.musicDirector:started(context);self.musicDirector:finished(now) end
  return
 end
 self.pendingTrack=nil
 self.current=track
 self.musicDirector:started(context)
 music.Volume=0;music.TimePosition=0;music:Play();fade(music,3,1)
end
-- How loud the music is right now, for things that move with it (owner,
-- Nov 26: "make any ambient enviroment particles noise responsive to the
-- music"). level: 0..1, the song's loudness against its own recent peak
-- (so quiet and loud songs both use the whole range); beat: 0..1, a pulse
-- that jumps when the loudness rises sharply and decays in about .35 s.
-- Both are 0 while music is off or everything is muted. Call once a frame.
function Soundscape:musicLevel(dt)
 local m=self.meter
 if not m then m={level=0,beat=0,fast=0,slow=0,peak=60};self.meter=m end
 dt=math.clamp(dt or 1/60,0,.25)
 local raw=0
 if self.current and not self.musicMuted and not self.allMuted and self.music.IsPlaying then
  raw=self.music.PlaybackLoudness or 0
 end
 m.peak=math.max(raw,m.peak-(m.peak-60)*math.min(1,dt*.12))
 local x=math.clamp(raw/math.max(m.peak,1),0,1)
 m.fast+=(x-m.fast)*math.min(1,dt*18)
 m.slow+=(x-m.slow)*math.min(1,dt*2.2)
 if m.fast-m.slow>.12 and m.fast>.35 then m.beat=math.max(m.beat,math.clamp((m.fast-m.slow)*3,0,1)) end
 m.beat=math.max(0,m.beat-dt/.35)
 m.level+=(m.fast-m.level)*math.min(1,dt*8)
 return m.level,m.beat
end
function Soundscape:setContext(combat,menu)
 self.combat=combat==true;self.menu=menu==true
 -- Owner, Nov 22: a little louder. Game mixes commonly sit music about
 -- 10-15 dB under the effects; .27 is about 11 dB under (was .14, ~17 dB).
 -- Lofi is a constant bed (Nov 26), so menus only dip it a little.
 local volume=self.musicMuted and 0 or (self.combat and .14 or (self.menu and .22 or .27))
 if volume~=self.lastMusicVolume then
  self.lastMusicVolume=volume
  if self.musicTween then self.musicTween:Cancel() end
  self.musicTween=fade(self.musicGroup,.45,volume)
 end
end
function Soundscape:toggleMusic()
 self.musicMuted=not self.musicMuted;self:setContext(self.combat,self.menu)
 if self.musicMuted then
  if self.current then self.musicDirector:finished(os.clock()) end
  self.current=nil;self.pendingTrack=nil;self.music:Stop()
 end
 self:_soundChanged()
 return not self.musicMuted
end
-- Tell the sound button to redraw (music on/off, everything muted).
function Soundscape:_soundChanged()
 if self.onSoundChanged then pcall(self.onSoundChanged) end
end
-- The sound button: music is off at the start, so a press turns it on (and
-- lifts a mute-all from M); a press with music playing turns it off.
-- Effects stay as they are. M still mutes everything (tools/studio_play.py).
function Soundscape:pressSoundButton()
 if self.allMuted then
  self:setAllMuted(false)
  if self.musicMuted then self:toggleMusic() end
 else
  self:toggleMusic()
 end
 return not self.musicMuted and not self.allMuted
end
function Soundscape:toggleEffects()
 self.effectsMuted=not self.effectsMuted;self.effectsGroup.Volume=self.effectsMuted and 0 or 1
 self.crystalGroup.Volume=self.effectsGroup.Volume
 if self.effectsMuted then
  for key in pairs(self.loops) do self:stopLoop(key,true) end
  local active=table.clone(self.active);for sound,anchor in pairs(active) do (anchor or sound):Destroy() end
 end
 return not self.effectsMuted
end
-- Mute everything (owner, Nov 24: "add a button to mute all sounds in
-- gameplay ... so sounds dont start going in the bg"). The soundscape's own
-- group goes to zero, and every other Sound on this client (other systems'
-- one-shots, scenery) is held at volume 0 while muted, including ones made
-- later; unmuting gives each its volume back. Also flags MA_AllMuted on the
-- local player, so a test harness can check it.
function Soundscape:setAllMuted(on)
 on=on==true
 if on==(self.allMuted==true) then return on end
 self.allMuted=on
 self.folder.Volume=on and 0 or 1
 local player=Players.LocalPlayer
 if player then pcall(function() player:SetAttribute('MA_AllMuted',on or nil) end) end
 for _,c in ipairs(self.muteConnections or {}) do c:Disconnect() end
 self.muteConnections={}
 if on then
  self.mutedSounds=setmetatable({},{__mode='k'})
  local function ours(x)
   local g=x.SoundGroup
   return x:IsDescendantOf(self.folder) or (g~=nil and (g==self.folder or g:IsDescendantOf(self.folder)))
  end
  local function mute(x)
   if not x:IsA('Sound') or ours(x) then return end
   if self.mutedSounds[x]==nil then self.mutedSounds[x]=x.Volume end
   x.Volume=0
   table.insert(self.muteConnections,x:GetPropertyChangedSignal('Volume'):Connect(function()
    if self.allMuted and x.Volume~=0 then self.mutedSounds[x]=x.Volume;x.Volume=0 end
   end))
  end
  local roots={workspace,SoundService,game:GetService('ReplicatedStorage')}
  if player then table.insert(roots,player) end
  for _,root in ipairs(roots) do
   for _,d in ipairs(root:GetDescendants()) do pcall(mute,d) end
   table.insert(self.muteConnections,root.DescendantAdded:Connect(function(d) pcall(mute,d) end))
  end
 else
  for x,volume in pairs(self.mutedSounds or {}) do pcall(function() x.Volume=volume end) end
  self.mutedSounds=nil
 end
 if self.muteButton and not self.muteButton:GetAttribute('Flat') then self.muteButton.Text=(on or self.musicMuted) and '🔇' or '🔊' end
 self:_soundChanged()
 return on
end
-- The mute button: a small round button at the top right (or M).
function Soundscape:attachMuteButton(gui)
 local b=Instance.new('TextButton');b.Name='MuteAllSounds';b.AnchorPoint=Vector2.new(1,0)
 b.Position=UDim2.new(1,-80,0,19);b.Size=UDim2.fromOffset(44,44);b.BackgroundColor3=Color3.fromRGB(12,15,24);b.BackgroundTransparency=.24
 b.Text=(self.allMuted or self.musicMuted) and '🔇' or '🔊';b.TextScaled=true;b.Font=Enum.Font.BuilderSansBold;b.TextColor3=Color3.new(1,1,1);b.AutoButtonColor=true;b.Parent=gui
 -- The same card as the HUD's (rounded, a faint edge).
 local corner=Instance.new('UICorner');corner.CornerRadius=UDim.new(0,12);corner.Parent=b
 local edge=Instance.new('UIStroke');edge.Color=Color3.new(1,1,1);edge.Transparency=.9;edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;edge.Parent=b
 local pad=Instance.new('UIPadding');pad.PaddingTop=UDim.new(0,8);pad.PaddingBottom=UDim.new(0,8);pad.PaddingLeft=UDim.new(0,8);pad.PaddingRight=UDim.new(0,8);pad.Parent=b
 self.muteButton=b
 b.Activated:Connect(function() self:pressSoundButton() end)
 game:GetService('UserInputService').InputBegan:Connect(function(input,processed)
  if not processed and input.KeyCode==Enum.KeyCode.M then self:setAllMuted(not self.allMuted) end
 end)
 -- (Studio only: a test harness that cannot press M asks with the LocalPlayer
 -- attribute MA_MuteRequest; tools/studio_play.py still checks MA_AllMuted.)
 local player=Players.LocalPlayer
 if player and game:GetService('RunService'):IsStudio() then
  local function ask() if player:GetAttribute('MA_MuteRequest')==true then self:setAllMuted(true) end end
  player:GetAttributeChangedSignal('MA_MuteRequest'):Connect(ask);ask()
 end
 return b
end
function Soundscape:_distance(position)
 local player=Players.LocalPlayer
 local root=player and player.Character and player.Character:FindFirstChild('HumanoidRootPart')
 local origin=root and root.Position or (workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position)
 return position and origin and (position-origin).Magnitude or 0
end
function Soundscape:_listenerStep()
 local player=Players.LocalPlayer
 local root=player and player.Character and player.Character:FindFirstChild('HumanoidRootPart')
 local kind,object=SoundService:GetListener()
 if root==self.listenerRoot and (not root or (kind==Enum.ListenerType.ObjectPosition and object==root)) then return end
 if root then
  -- Position follows the character; stereo orientation still follows the camera.
  SoundService:SetListener(Enum.ListenerType.ObjectPosition,root)
  SoundService:SetAttribute('DroneBlowerListenerOwner',self.listenerToken)
 elseif SoundService:GetAttribute('DroneBlowerListenerOwner')==self.listenerToken then
  SoundService:SetListener(Enum.ListenerType.Camera)
 end
 self.listenerRoot=root
end
-- The drones' timbres (DroneMoods.VOICES names one per shell): sound
-- effects put on one beep, so the same clean tone becomes a round boop, a
-- bubble, a buzz, a lullaby, a glassy ping.
local function effect(sound,class,props)
 local e=Instance.new(class)
 for k,v in pairs(props) do e[k]=v end
 e.Parent=sound
end
local TONES={
 -- round and soft: the top cut off
 soft=function(s) effect(s,'EqualizerSoundEffect',{LowGain=2,MidGain=-3,HighGain=-14}) end,
 -- a bubble: a fast wobble in the level
 bubble=function(s) effect(s,'TremoloSoundEffect',{Frequency=22,Depth=.6,Duty=.5});effect(s,'EqualizerSoundEffect',{LowGain=1,MidGain=0,HighGain=-12}) end,
 -- a little twang, a hair doubled
 twang=function(s) effect(s,'ChorusSoundEffect',{Depth=.25,Rate=6,Mix=.55});effect(s,'EqualizerSoundEffect',{LowGain=-2,MidGain=2,HighGain=-8}) end,
 -- buzzy and electric, very short
 zap=function(s) effect(s,'DistortionSoundEffect',{Level=.32});effect(s,'EqualizerSoundEffect',{LowGain=-8,MidGain=0,HighGain=-10}) end,
 -- two voices in one
 duet=function(s) effect(s,'ChorusSoundEffect',{Depth=.45,Rate=2.5,Mix=.7});effect(s,'EqualizerSoundEffect',{LowGain=1,MidGain=-2,HighGain=-12}) end,
 -- a tiny high squeak
 tiny=function(s) effect(s,'EqualizerSoundEffect',{LowGain=-6,MidGain=0,HighGain=-9}) end,
 -- a slow wobble, low: a lullaby
 lull=function(s) effect(s,'TremoloSoundEffect',{Frequency=7,Depth=.35,Duty=.5});effect(s,'EqualizerSoundEffect',{LowGain=3,MidGain=-4,HighGain=-16}) end,
 -- a scanner ping with a short echo
 scan=function(s) effect(s,'EchoSoundEffect',{Delay=.07,Feedback=.25,DryLevel=0,WetLevel=-9});effect(s,'EqualizerSoundEffect',{LowGain=-3,MidGain=1,HighGain=-10}) end,
 -- two pings a moment apart
 pair=function(s) effect(s,'EchoSoundEffect',{Delay=.11,Feedback=0,DryLevel=0,WetLevel=-5});effect(s,'EqualizerSoundEffect',{LowGain=0,MidGain=-2,HighGain=-12}) end,
 -- glassy: a little ring after it
 glass=function(s) effect(s,'ReverbSoundEffect',{DecayTime=.9,Density=.6,Diffusion=.8,DryLevel=0,WetLevel=-8});effect(s,'EqualizerSoundEffect',{LowGain=-6,MidGain=0,HighGain=-6}) end,
}
function Soundscape:_voice(name,position,looped,options)
 local cue=CUES[name];local id=cue.ids and cue.ids[self.random:NextInteger(1,#cue.ids)] or cue.id
 local template=self.bank[id]
 if looped and cue.loopFallback and not (template and template.IsLoaded) then template=self.bank[cue.loopFallback] end
 local ready=template and template.IsLoaded
 -- A missing sustained clip stays silent; never loop a generic fallback beep.
 if (looped or cue.skipMissing) and not ready then return nil end
 local sound=ready and template:Clone() or Instance.new('Sound')
 sound.Name=name;sound.SoundGroup=self.effectsGroup
 if cue.softLaser then
  -- Remove the piercing upper bands on laser voices only. Shared templates
  -- stay untouched, so crystal cracks and other jobs retain their character.
  local eq=Instance.new('EqualizerSoundEffect');eq.Name='SoftLaserTone'
  eq.LowGain=0;eq.MidGain=-9;eq.HighGain=-20;eq.Parent=sound
 end
 if not ready then sound.SoundId='rbxasset://sounds/'..(cue.fallback or 'action_get_up.mp3') end
 sound.Volume=0
 -- Sample a voice once so live charge bends don't pick up frame-to-frame jitter.
 local spread=cue.exact and 0 or looped and (cue.softLaser and .02 or .04) or (cue.softLaser and .03 or .08)
 local pitchFactor=self.random:NextNumber(1-spread,1+spread)
 sound.PlaybackSpeed=(cue.pitch or 1)*pitchFactor
 local clipDuration
 if cue.naturalTail and ready then clipDuration=cue.duration end
 if cue.rockCuts and ready then
  local pool=AudioFeedback.rockPool(options and options.rockSize)
  local cuts=ROCK_CUTS[pool]
  self.lastRockCut=self.lastRockCut or {}
  local previous=self.lastRockCut[pool]
  local index=AudioFeedback.variantIndex(#cuts,previous,self.random:NextInteger(1,previous and #cuts-1 or #cuts))
  self.lastRockCut[pool]=index
  local cut=cuts[index]
  -- Engine-enforced bounds prevent another cut playing if a frame stalls.
  sound.PlaybackRegionsEnabled=true
  sound.PlaybackRegion=NumberRange.new(cut.start,cut.start+cut.duration)
  sound.TimePosition=cut.start;clipDuration=cut.duration
 end
 -- A slice of a longer recording: region={start,stop} seconds (loops
 -- stay inside it too).
 if cue.region and ready then
  sound.PlaybackRegionsEnabled=true
  sound.PlaybackRegion=NumberRange.new(cue.region[1],cue.region[2])
  if looped then sound.LoopRegion=NumberRange.new(cue.region[1],cue.region[2]) end
  sound.TimePosition=cue.region[1]
  if not looped then clipDuration=cue.region[2]-cue.region[1] end
 end
 sound.Looped=looped;sound.PlayOnRemove=false
 local anchor
 if position then
  anchor=Instance.new('Part');anchor.Name='ActionAudio';anchor.Size=Vector3.one*.05
  anchor.Anchored=true;anchor.Transparency=1;anchor.CanCollide=false;anchor.CanTouch=false;anchor.CanQuery=false;anchor.CastShadow=false
  anchor.Position=position;anchor.Parent=self.effectParent
  sound.RollOffMode=Enum.RollOffMode.Linear;sound.RollOffMinDistance=cue.nearDistance or 14;sound.RollOffMaxDistance=cue.range or 80
 end
 sound.Parent=anchor or self.folder;self.voices+=1
 self.cueVoices[name]=(self.cueVoices[name] or 0)+1
 self.active[sound]=anchor or false
 sound.Destroying:Once(function()
  self.active[sound]=nil;self.voices=math.max(0,self.voices-1)
  self.cueVoices[name]=math.max(0,(self.cueVoices[name] or 0)-1)
 end)
 return sound,anchor,pitchFactor,clipDuration
end
-- A rock cue played on glass, salt or wood ground (DigCube.groundKind) plays
-- that ground's own one instead: its break, its hit (crack) or its chips
-- (tink). A little of the caller's pitch is kept, so steps and variety
-- remain. If the ground's clip has not loaded, the rock cue plays.
local ROCK_ROLE={
 crystal_split='break',shovel_break='break',
 crystal_impact='crack',breaker_contact='crack',breaker_fracture='crack',stone_land='crack',
 rock_clack='crack',rubble='crack',crystal_snap='crack',shovel_bite='crack',pick_strike='crack',
 gravel_clink='tink',crystal_release_tink='tink',crystal_fall_tink='tink',crystal_chip='tink',rubble_in='tink',
}
local GROUND_SOUNDS={
 glass={['break']='glass_break',crack='glass_crack',tink='glass_tink'},
 salt={['break']='salt_break',crack='salt_crack',tink='salt_tink'},
 wood={['break']='wood_break',crack='wood_knock',tink='wood_tink'},
}
function Soundscape:play(name,position,options)
 local role=position and ROCK_ROLE[name]
 -- (self.groundAt: DigCube.groundKind, handed in by the client; DigCube is
 -- not reachable from here. Until then, plain rock.)
 local kind=role and self.groundAt and self.groundAt(position.X,position.Z)
 local alt=kind and GROUND_SOUNDS[kind] and GROUND_SOUNDS[kind][role]
 if alt then
  local c=CUES[alt]
  local first=self.bank[c.ids and c.ids[1] or c.id]
  if first and first.IsLoaded then
   name=alt
   options={level=options and options.level,pitch=((options and options.pitch) or 1)^.3}
  end
 end
 local cue=CUES[name];local now=os.clock()
 if self.closed or self.effectsMuted or not cue or self.voices>=(cue.reserved and 25 or 22) or now<(self.cooldowns[name] or 0) then return end
 if (self.cueVoices[name] or 0)>=(cue.maxVoices or 5) then return end
 if position and self:_distance(position)>(cue.range or 80) then return end
 -- (A loop cue played once, e.g. gem_ready, has no cooldown or length:
 -- it threw here and cut short whatever played it, Nov 28.)
 self.cooldowns[name]=now+(cue.cooldown or .1)
 local sound,anchor,_,clipDuration=self:_voice(name,position,false,options);if not sound then return end
 local volume=cue.volume/math.sqrt(1+self.voices*.07)*(options and options.level or 1)
 if options and options.pitch then sound.PlaybackSpeed*=options.pitch end
 local toned=options and options.tone and TONES[options.tone]
 if toned then toned(sound) end
 sound.Ended:Once(function() if anchor then anchor:Destroy() else sound:Destroy() end end)
 if cue.instant then sound.Volume=volume end
 sound:Play()
 -- A slide: the pitch bends as the note sounds (a chirp, a droop).
 local glide=options and options.glide
 if glide then
  TweenService:Create(sound,TweenInfo.new(glide[2] or .13,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{PlaybackSpeed=sound.PlaybackSpeed*glide[1]}):Play()
 end
 if not cue.instant then fade(sound,cue.attack or .025,volume) end
 -- Imported clips keep their decay, including when pitch lowers playback speed.
 local duration=clipDuration and clipDuration/math.max(.1,sound.PlaybackSpeed) or cue.duration
  or (sound.TimeLength>0 and math.min(4,sound.TimeLength/math.max(.1,sound.PlaybackSpeed))) or 1.5
 local tail=clipDuration and .035 or .22
 task.delay(math.max(.05,duration-tail),function() if sound.Parent then fade(sound,clipDuration and .03 or .18,0) end end)
 Debris:AddItem(anchor or sound,duration+.10)
 if cue.layers then
  for _,layer in ipairs(cue.layers) do self:play(layer,position,{level=options and options.level or 1}) end
 end
end
-- A little melody of beeps at a place: notes is a list of {ratio, at}
-- (pitch ratio against voice, seconds after the first). voice is the
-- drone's own pitch, so each drone always sounds like itself.
-- voice may also be a table (DroneMoods.voice, owner Dec 6: "get better
-- cuter beeping noises (and different ones for different drones)"):
-- {pitch, tone (a TONES name), bend (each note slides this much up or down
-- as it sounds, a chirp instead of a flat beep), harmony (a quieter second
-- note at this ratio over each, the twin's two halves), echo}. A note may
-- carry its own slide as note[4].
function Soundscape:beeps(position,notes,voice,level)
 local v=type(voice)=='table' and voice or nil
 local base=v and v.pitch or voice or .6
 for _,note in ipairs(notes) do
  local slide=note[4] or (v and v.bend and 1+v.bend) or nil
  local function one()
   local opts={pitch=base*note[1],level=(level or 1)*(note[3] or 1),tone=v and v.tone,glide=slide and {slide,v and v.glide or .13} or nil}
   self:play('beep',position,opts)
   if v and v.harmony then
    self:play('beep',position,{pitch=base*note[1]*v.harmony,level=opts.level*.45,tone=opts.tone,glide=opts.glide})
   end
  end
  if (note[2] or 0)<=0 then one() else task.delay(note[2],one) end
 end
end
function Soundscape:stopLoop(key,immediate)
 local loop=self.loops[key];if not loop then return end
 self.loops[key]=nil;self.loopCount=math.max(0,self.loopCount-1)
 if immediate or not loop.sound.Parent then (loop.anchor or loop.sound):Destroy()
 else fade(loop.sound,.12,0);Debris:AddItem(loop.anchor or loop.sound,.14) end
end
function Soundscape:setLoop(key,name,position,level,pitch)
 local cue=CUES[name];local loop=self.loops[key];local now=os.clock()
 if self.closed or self.effectsMuted or not cue or typeof(position)~='Vector3' or self:_distance(position)>(cue.range or 80) or (level or 1)<=0 then self:stopLoop(key);return end
 if loop and (loop.name~=name or not loop.sound.Parent) then self:stopLoop(key);loop=nil end
 if not loop then
  -- Six spatial beds, with priority and proximity eviction, leave room for
  -- impacts/rewards. A swarm never creates an unbounded choir of motors.
  if self.loopCount>=6 then
   local worstKey,worstScore
   for candidate,item in pairs(self.loops) do
    local score=(CUES[item.name].priority or 1)*100-self:_distance(item.anchor.Position)
    if not worstScore or score<worstScore then worstKey=candidate;worstScore=score end
   end
   local score=(cue.priority or 1)*100-self:_distance(position)
   if not worstScore or score<=worstScore+5 then return end
   self:stopLoop(worstKey)
  end
  if self.voices>=(cue.reserved and 25 or 22) then return end
  local sound,anchor,pitchFactor=self:_voice(name,position,true);if not sound then return end
  loop={sound=sound,anchor=anchor,name=name,seen=now,step=now,pitchFactor=pitchFactor};self.loops[key]=loop;self.loopCount+=1
  sound:Play()
 end
 local dt=math.clamp(now-loop.step,1/240,.1);loop.step=now;loop.seen=now
 if loop.anchor then loop.anchor.Position=position end
 local volume=cue.volume*(level or 1)/math.sqrt(1+self.loopCount*.12)
 loop.sound.Volume+=(volume-loop.sound.Volume)*(1-math.exp(-dt*(cue.reserved and 21 or cue.softLaser and 8 or 14)))
 loop.sound.PlaybackSpeed=(cue.pitch or 1)*(pitch or 1)*loop.pitchFactor
end
function Soundscape:update()
 if self.closed then return end
 self:_listenerStep()
 local now=os.clock()
 for key,loop in pairs(self.loops) do
  -- Stop even if an interrupted renderer never gets another cleanup callback.
  if now-loop.seen>(CUES[loop.name].hold or .3) or not loop.sound.Parent then self:stopLoop(key) end
 end
end
function Soundscape:updateDrone(source,position,now)
 local record=self.droneStates[source]
 if not record then record={workKey={},flightKey={}};self.droneStates[source]=record end
 local function a(name) return source:GetAttribute(name) end
 local state=a('State');local hp=a('HP') or 0
 local player=Players.LocalPlayer
 local sample={state=state,life=a('Life'),dead=hp<=0 or state=='Destroyed' or state=='Reprinting',
  paused=a('WorkPaused')==true or a('MotionPaused')==true,at=a('SnapshotAt'),chargeAt=a('ChargeAt'),sale=a('CourierSaleSerial') or 0,saleAt=a('CourierSaleAt'),
  physical=(a('DeliverySlots') or 0)>0,ownCourier=player and a('Owner')==player.UserId}
 local cues,mode=AudioFeedback.drone(record,sample,now)
 -- The production beam renderer owns this rising tone for both real drones
 -- and preview displays. Avoid a second charge loop from the state observer.
 if mode=='charge' and self.chargeFromRenderer then mode=nil end
 for _,name in ipairs(cues) do
  if name=='counter_settle' then
   local counter=a('SellPosition')
   if typeof(counter)=='Vector3' then self:play(name,counter) end
  elseif name~='laser_start' or not self.chargeFromRenderer then self:play(name,position) end
 end
 if mode then
  local start,duration
  if state=='Warmup' then start=a('WarmupStart');duration=a('WarmupDuration')
  elseif state=='RepairCharge' then start=a('RepairChargeAt');duration=a('RepairChargeDuration')
  elseif state=='BreakerWindup' then start=a('BreakerPhaseAt');duration=.8 end
  local q=start and duration and math.clamp((now-start)/math.max(.01,duration),0,1) or .6
  self:setLoop(record.workKey,mode,position,.65+.35*q,.8+.4*q)
 else self:stopLoop(record.workKey) end
 local velocity=a('Velocity');local speed=typeof(velocity)=='Vector3' and velocity.Magnitude or 0
 if not sample.dead and not sample.paused and AudioFeedback.fresh(sample.at,now) and speed>2 then
  self:setLoop(record.flightKey,'flight',position,math.clamp(speed/18,.2,1),.85+math.min(speed,30)/65)
 else self:stopLoop(record.flightKey) end
end
function Soundscape:forgetDrone(source)
 local record=self.droneStates[source];if not record then return end
 self:stopLoop(record.workKey);self:stopLoop(record.flightKey);self.droneStates[source]=nil
end
function Soundscape:bindUI(root)
 if self.uiConnection then self.uiConnection:Disconnect() end
 local function bind(object)
  if not object:IsA('GuiButton') then return end
  -- Instance-owned connections disappear with rebuilt menus. Do not retain
  -- every historical button in the soundscape's lifetime connection list.
  object.Activated:Connect(function()
   if object.Active and object:GetAttribute('Enabled')~=false then self:play('click') end
  end)
 end
 for _,object in ipairs(root:GetDescendants()) do bind(object) end
 self.uiConnection=root.DescendantAdded:Connect(bind)
end
function Soundscape:observeProfile(previous,current)
 -- Joining/reconnecting is silent. Only replicated, confirmed changes make a reward cue.
 if current.pendingTransaction then return end
 previous=self.confirmedProfile or (previous and not previous.pendingTransaction and previous or nil)
 self.confirmedProfile=current
 if not previous then return end
 local before,after=previous.run,current.run
 local shopChanged=false
 for id,level in pairs(after.shopLevels or {}) do if level>((before.shopLevels or {})[id] or 0) then shopChanged=true;break end end
 if before.id~=after.id then
  if #current.fleet>#previous.fleet then self:play('prestige') end
 elseif #after.cards>#before.cards then self:play('upgrade')
 elseif shopChanged then self:play('upgrade')
 elseif (after.saleEarnings or 0)>(before.saleEarnings or 0) then self:play('sale') end
 if before.id==after.id then
  local function cargo(run) local total=0;for _,units in pairs(run.cargo or {}) do total+=units end;return total end
  local capacity=current.capacity or 100
  if cargo(before)<(previous.capacity or 100) and cargo(after)>=capacity then self:play('full') end
 end
end
function Soundscape:destroy()
 self.closed=true
 if self.musicTween then self.musicTween:Cancel() end
 if self.uiConnection then self.uiConnection:Disconnect() end
 for key in pairs(self.loops) do self:stopLoop(key,true) end
 local active=table.clone(self.active);for sound,anchor in pairs(active) do (anchor or sound):Destroy() end
 self.droneStates={}
 if SoundService:GetAttribute('DroneBlowerListenerOwner')==self.listenerToken then
  local kind,object=SoundService:GetListener()
  if (kind==Enum.ListenerType.ObjectPosition and object==self.listenerRoot) or not self.listenerRoot then
   local previous=self.listenerObject
   if typeof(previous)=='Instance' and not previous.Parent then SoundService:SetListener(Enum.ListenerType.Camera)
   else SoundService:SetListener(self.listenerType,previous) end
  end
  SoundService:SetAttribute('DroneBlowerListenerOwner',nil)
 end
 self.folder:Destroy()
end
return Soundscape
