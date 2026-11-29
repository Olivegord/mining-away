-- A drawn rope: the gem tether's verlet rope (GemTether stepRope), on its
-- own so the automation drones' hoses, grappling ropes and charging cables
-- hang, swing and pull taut the same way (owner, Nov 26: "most of these
-- drones should use the amazing rope system in place for dragging ores").
-- Client only. NODES points under gravity, kept to their length; the first
-- end pinned, the last end pinned or (no `b`) free, swinging under gravity.
local Rope={}
Rope.__index=Rope
local GRAVITY=-80

function Rope.new(parent: Instance,o: any)
 o=o or {}
 local n=o.nodes or 10
 local self=setmetatable({n=n,nodes={},prev={},width=o.width or .13,color=o.color or Color3.fromRGB(214,190,140),
  taut=o.taut,damp=o.damp or .96,shown=true},Rope)
 local holder=Instance.new('Part');holder.Name=o.name or 'Rope';holder.Anchored=true;holder.CanCollide=false;holder.CanQuery=false
 holder.CanTouch=false;holder.Transparency=1;holder.Size=Vector3.one*.1;holder.CFrame=CFrame.new();holder.Parent=parent
 local atts,beams={},{}
 for i=1,n do
  self.nodes[i]=Vector3.zero;self.prev[i]=Vector3.zero
  local a=Instance.new('Attachment');a.Parent=holder;atts[i]=a
 end
 for i=1,n-1 do
  local b=Instance.new('Beam');b.Attachment0=atts[i];b.Attachment1=atts[i+1];b.FaceCamera=true;b.Segments=1
  b.Width0=self.width;b.Width1=self.width;b.LightInfluence=o.lightInfluence or .6;b.LightEmission=o.emission or .1
  b.Color=ColorSequence.new(self.color);b.Transparency=NumberSequence.new(0);b.Parent=holder;beams[i]=b
 end
 self.holder=holder;self.atts=atts;self.beams=beams
 return self
end

-- Every point at `at` (a rope just paid out).
function Rope:reset(at: Vector3)
 for i=1,self.n do self.nodes[i]=at;self.prev[i]=at end
end

-- One step: a pinned at the first point, b at the last (nil: a free end),
-- `length` the rope's length. Returns the last point.
function Rope:step(a: Vector3,b: Vector3?,length: number,dt: number): Vector3
 local n=self.n
 local nodes,prev=self.nodes,self.prev
 local seg=math.max(.01,length/(n-1))
 local g=Vector3.yAxis*GRAVITY*dt*dt
 nodes[1]=a;prev[1]=a
 local last=b and n-1 or n
 if b then nodes[n]=b;prev[n]=b end
 for i=2,last do
  local p=nodes[i]
  local v=(p-prev[i])*self.damp
  prev[i]=p
  nodes[i]=p+v+g
 end
 for _=1,8 do
  for i=1,n-1 do
   local p,q=nodes[i],nodes[i+1]
   local d=q-p
   local m=d.Magnitude
   if m>seg and m>1e-4 then
    local fix=d*((m-seg)/m)
    if i==1 then nodes[i+1]=q-fix
    elseif i+1==n and b then nodes[i]=p+fix
    else nodes[i]=p+fix*.5;nodes[i+1]=q-fix*.5 end
   end
  end
 end
 if self.shown then for i=1,n do self.atts[i].Position=nodes[i] end end
 return nodes[n]
end

-- Laid straight from a to b: a rope pulled taut (owner, Nov 28 latest: the
-- pull's lines "are currently just slack the whole time. that make no
-- sense"). `shake` studs at most pushed along `side`, most in the middle,
-- flickering with `t`: the line shivering as a heave bites. No sag, no swing.
function Rope:straight(a: Vector3,b: Vector3,shake: number?,side: Vector3?,t: number?)
 local n=self.n
 for i=1,n do
  local u=(i-1)/(n-1)
  local p=a:Lerp(b,u)
  if shake and shake>0 and side then p+=side*(shake*math.sin(u*math.pi)*math.sin((t or 0)*55+u*7)) end
  self.nodes[i]=p;self.prev[i]=p
 end
 if self.shown then for i=1,n do self.atts[i].Position=self.nodes[i] end end
end
-- A point a share t (0 first end .. 1 last end) along the rope.
function Rope:at(t: number): Vector3
 local f=1+math.clamp(t,0,1)*(self.n-1)
 local i=math.min(self.n-1,math.floor(f))
 return self.nodes[i]:Lerp(self.nodes[i+1],f-i)
end
function Rope:tip(): Vector3 return self.nodes[self.n] end
-- The direction the rope leaves its last point (for a hook or a nozzle).
function Rope:tipDir(): Vector3
 local d=self.nodes[self.n]-self.nodes[self.n-1]
 return d.Magnitude>1e-3 and d.Unit or -Vector3.yAxis
end

function Rope:style(color: Color3?,width: number?)
 if color and color~=self.color then
  self.color=color
  local seq=ColorSequence.new(color)
  for _,b in ipairs(self.beams) do b.Color=seq end
 end
 if width and math.abs(width-self.width)>1e-3 then
  self.width=width
  for _,b in ipairs(self.beams) do b.Width0=width;b.Width1=width end
 end
end
function Rope:show(on: boolean)
 if on==self.shown then return end
 self.shown=on
 for _,b in ipairs(self.beams) do b.Enabled=on end
end
function Rope:destroy()
 self.holder:Destroy()
end

return Rope
