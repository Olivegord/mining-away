-- Per-listener lofi playlist (owner, Nov 26: "the game will be moving towards
-- LOFI mining, or cozy mining. that means get some lofi tracks playing and
-- remove the current songs from the song list").
--
-- A shuffled bag: every track plays once before any repeats, a new bag never
-- starts with the track that just ended, and a short breath separates songs
-- so it feels like a radio rather than cues. Mining and sales no longer pick
-- the music; observe and sale stay so callers need no change.
local Music = {}
Music.__index = Music

Music.GAP = {3, 8} -- seconds of quiet between songs

-- tracks: the playlist keys (at least one). The first song starts at once.
function Music.new(random, now, tracks)
 assert(type(tracks)=='table' and #tracks>0,'MusicDirector needs a playlist')
 return setmetatable({random=random,tracks=table.clone(tracks),queue={},quietUntil=now}, Music)
end

function Music:_refill()
 local bag=table.clone(self.tracks)
 for i=#bag,2,-1 do
  local j=self.random:NextInteger(1,i)
  bag[i],bag[j]=bag[j],bag[i]
 end
 -- Never the same song twice in a row across a bag boundary.
 if #bag>1 and bag[1]==self.last then bag[1],bag[#bag]=bag[#bag],bag[1] end
 self.queue=bag
end

function Music:observe() end
function Music:sale() end

-- The song to start now, or nil while the gap between songs runs.
function Music:eligible(now)
 if now<self.quietUntil then return nil end
 if #self.queue==0 then self:_refill() end
 return self.queue[1]
end

function Music:started(key)
 if self.queue[1]==key then table.remove(self.queue,1) end
 self.last=key
end

function Music:finished(now)
 self.quietUntil=now+self.random:NextNumber(Music.GAP[1],Music.GAP[2])
end

return Music
