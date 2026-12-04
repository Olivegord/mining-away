-- Every hit is server-owned. Safe home, spawn shields and cover are respected.
-- (Owner, Dec 3, later: "i know i said earlier no actual dying. well i take
-- that back. bring back the healthbar for taking damage": a hit takes its
-- amount of health again, at most H.MAX_HIT of it, and still knocks you
-- down. The text below is the Nov 26 rule it replaced.)
-- Nobody dies (owner, Nov 26: "the game should be a lot more chill, so no
-- dying. instead, just keep the ragdolls as that is punishment enough"): a
-- hit never takes health. A hard hit (a blast, a strike, a storm rock)
-- knocks you off your feet through ctx.knock(p, velocity), the same ragdoll
-- the storm rocks use; grazing a beam does nothing.
local H={};H.__index=H
H.KNOCK_INTERVAL=2.4 -- seconds before the same player can be knocked down again
H.MAX_HIT=45 -- health one hit can take (of 100)
function H.new(ctx) return setmetatable({ctx=ctx},H) end
function H:hit(p,amount,from,key,interval,impulse)
 if not impulse then return end
 local ctx=self.ctx;local hr=ctx.root(p);if not hr then return end
 local character=p.player.Character
 local humanoid=character and character:FindFirstChildOfClass('Humanoid')
 if not humanoid or humanoid.Health<=0 or (hr.Position-ctx.home).Magnitude<23
  or character:FindFirstChildOfClass('ForceField') then return end
 p.hazardAt=p.hazardAt or {};local now=ctx.now()
 -- Bounded categories keep a long server from accumulating per-projectile keys.
 if now<(p.hazardAt[key] or 0) or now<(p.hazardAt.knock or 0) then return end
 if not ctx.clear(from,hr.Position,character) then return end
 p.hazardAt[key]=now+(interval or .25)
 p.hazardAt.knock=now+H.KNOCK_INTERVAL
 p.player:SetAttribute('MA_HurtAt',now)
 humanoid:TakeDamage(math.clamp(amount or 0,0,H.MAX_HIT))
 local away=hr.Position-from;away=Vector3.new(away.X,0,away.Z)
 if away.Magnitude>.01 then away=away.Unit else away=Vector3.new(1,0,0) end
 local strength=math.clamp((amount or 0)/30,.35,1)
 local push=math.max(impulse,22+26*strength)
 local velocity=away*push+Vector3.new(0,12+14*strength,0)
 if ctx.knock then ctx.knock(p,velocity) else hr:ApplyImpulse(velocity*hr.AssemblyMass) end
end
function H:beam(_from,_to,_amount,_key)
 -- Beams graze; nothing happens (no damage in the cozy game).
end
function H:blast(position,radius,amount,key)
 for _,p in pairs(self.ctx.players) do
  local hr=self.ctx.root(p);local distance=hr and (hr.Position-position).Magnitude or math.huge
  if distance<radius then self:hit(p,amount*(1-.65*distance/radius),position,key or 'explosion',.35,18*(1-distance/radius)) end
 end
end
return H
