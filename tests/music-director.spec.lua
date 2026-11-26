local Music=require('../src/MusicDirector')
-- Deterministic: NextInteger picks the top of its range (no swap), NextNumber the bottom.
local random={NextNumber=function(_,minimum) return minimum end,NextInteger=function(_,_,maximum) return maximum end}

local director=Music.new(random,0,{'A','B','C'})
assert(director:eligible(0),'the first song starts at once')
local played={}
local now=0
for _=1,3 do
 local key=assert(director:eligible(now),'a song is due after the gap')
 assert(not played[key],'every song plays once before any repeats')
 played[key]=true
 director:started(key)
 now+=120
 director:finished(now)
 assert(director:eligible(now)==nil,'a short quiet gap follows each song')
 now+=Music.GAP[1]
end
assert(played.A and played.B and played.C,'the whole bag played')
local nextKey=director:eligible(now)
assert(nextKey and nextKey~=director.last,'a new bag never repeats the last song')

-- Mining and sales no longer pick the music.
director:observe(now,'Amber',true)
director:sale(now,{id='x',cash=1,full=true})
assert(director:eligible(now)==nextKey)

-- One-song playlists still loop.
local solo=Music.new(random,0,{'Only'})
assert(solo:eligible(0)=='Only');solo:started('Only');solo:finished(10)
assert(solo:eligible(10+Music.GAP[1])=='Only')
print('PASS lofi playlist: shuffled bag, no repeats, short gaps')
