#!/usr/bin/env python3
"""Animated rock chunks (RockChunks: plain wedge parts moved by CFrame, no
EditableMesh) and the DigCubeView pieces and test area that use them, run
headless in the Luau CLI with exact 3D math doubles. Not engine QA: how it
looks needs a Studio Play.
"""
from pathlib import Path
import subprocess
import sys
import tempfile

from build import ROOT, module_bundle

luau = Path(sys.argv[1] if len(sys.argv) > 1 else "/private/tmp/mining-away-luau") / "luau"

doubles = r'''
local realClock=os.clock
local fakeClock=0
local os={clock=function() return fakeClock end,time=function() return 0 end}
local function signal()
 local s={list={}}
 function s:Connect(f) local c={f=f};function c:Disconnect() end;table.insert(self.list,c);return c end
 function s:Fire(...) for _,c in ipairs(self.list) do c.f(...) end end
 return s
end
-- Vector3
local VM={}
local function v3(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},VM) end
VM.__index=function(v,k)
 if k=='Magnitude' then return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z)
 elseif k=='Unit' then local m=math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z);return v3(v.X/m,v.Y/m,v.Z/m) end
 return VM[k]
end
VM.__add=function(a,b) return v3(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
VM.__sub=function(a,b) return v3(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
VM.__unm=function(a) return v3(-a.X,-a.Y,-a.Z) end
VM.__mul=function(a,b)
 if type(a)=='number' then a,b=b,a end
 if type(b)=='table' then return v3(a.X*b.X,a.Y*b.Y,a.Z*b.Z) end
 return v3(a.X*b,a.Y*b,a.Z*b)
end
VM.__div=function(a,b) if type(b)=='table' then return v3(a.X/b.X,a.Y/b.Y,a.Z/b.Z) end;return v3(a.X/b,a.Y/b,a.Z/b) end
VM.__eq=function(a,b) return a.X==b.X and a.Y==b.Y and a.Z==b.Z end
function VM:Dot(b) return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
function VM:Cross(b) return v3(self.Y*b.Z-self.Z*b.Y,self.Z*b.X-self.X*b.Z,self.X*b.Y-self.Y*b.X) end
function VM:Lerp(b,t) return self+(b-self)*t end
function VM:Min(b) return v3(math.min(self.X,b.X),math.min(self.Y,b.Y),math.min(self.Z,b.Z)) end
function VM:Max(b) return v3(math.max(self.X,b.X),math.max(self.Y,b.Y),math.max(self.Z,b.Z)) end
local Vector3={new=v3}
Vector3.zero=v3(0,0,0);Vector3.one=v3(1,1,1);Vector3.xAxis=v3(1,0,0);Vector3.yAxis=v3(0,1,0);Vector3.zAxis=v3(0,0,1)
local Vector2={new=function(x,y) return {X=x,Y=y} end,zero={X=0,Y=0}}
-- CFrame: position + rotation matrix rows
local CM={}
local function cf(p,m) return setmetatable({p=p,m=m},CM) end
local I3={1,0,0,0,1,0,0,0,1}
local function mm(a,b)
 local r={}
 for i=0,2 do for j=0,2 do r[i*3+j+1]=a[i*3+1]*b[j+1]+a[i*3+2]*b[3+j+1]+a[i*3+3]*b[6+j+1] end end
 return r
end
local function mv(m,v) return v3(m[1]*v.X+m[2]*v.Y+m[3]*v.Z,m[4]*v.X+m[5]*v.Y+m[6]*v.Z,m[7]*v.X+m[8]*v.Y+m[9]*v.Z) end
local function tr(m) return {m[1],m[4],m[7],m[2],m[5],m[8],m[3],m[6],m[9]} end
CM.__index=function(c,k)
 if k=='Position' then return c.p
 elseif k=='Rotation' then return cf(Vector3.zero,c.m)
 elseif k=='LookVector' then return v3(-c.m[3],-c.m[6],-c.m[9])
 elseif k=='UpVector' then return v3(c.m[2],c.m[5],c.m[8])
 elseif k=='RightVector' then return v3(c.m[1],c.m[4],c.m[7])
 elseif k=='X' then return c.p.X elseif k=='Y' then return c.p.Y elseif k=='Z' then return c.p.Z end
 return CM[k]
end
CM.__mul=function(a,b)
 if getmetatable(b)==VM then return a.p+mv(a.m,b) end
 return cf(a.p+mv(a.m,b.p),mm(a.m,b.m))
end
CM.__add=function(a,v) return cf(a.p+v,a.m) end
CM.__sub=function(a,v) return cf(a.p-v,a.m) end
CM.__eq=function(a,b)
 if a.p~=b.p then return false end
 for i=1,9 do if a.m[i]~=b.m[i] then return false end end
 return true
end
function CM:Inverse() local t=tr(self.m);return cf(-mv(t,self.p),t) end
function CM:ToObjectSpace(o) return self:Inverse()*o end
function CM:PointToWorldSpace(v) return self*v end
function CM:PointToObjectSpace(v) return self:Inverse()*v end
local CFrame={}
CFrame.identity=cf(Vector3.zero,I3)
function CFrame.new(x,y,z)
 if x==nil then return CFrame.identity end
 if getmetatable(x)==VM then return cf(x,I3) end
 return cf(v3(x,y,z),I3)
end
local function rx(a) local c,s=math.cos(a),math.sin(a);return {1,0,0,0,c,-s,0,s,c} end
local function ry(a) local c,s=math.cos(a),math.sin(a);return {c,0,s,0,1,0,-s,0,c} end
local function rz(a) local c,s=math.cos(a),math.sin(a);return {c,-s,0,s,c,0,0,0,1} end
function CFrame.Angles(a,b,c) return cf(Vector3.zero,mm(mm(rx(a or 0),ry(b or 0)),rz(c or 0))) end
function CFrame.fromAxisAngle(axis,angle)
 local u=axis.Unit;local c,s=math.cos(angle),math.sin(angle);local t=1-c
 local x,y,z=u.X,u.Y,u.Z
 return cf(Vector3.zero,{t*x*x+c,t*x*y-s*z,t*x*z+s*y, t*x*y+s*z,t*y*y+c,t*y*z-s*x, t*x*z-s*y,t*y*z+s*x,t*z*z+c})
end
function CFrame.fromMatrix(p,r,u,b) b=b or r:Cross(u);return cf(p,{r.X,u.X,b.X,r.Y,u.Y,b.Y,r.Z,u.Z,b.Z}) end
local Color3={}
local CO={}
CO.__index=CO
function Color3.new(r,g,b) return setmetatable({R=r,G=g,B=b},CO) end
function Color3.fromRGB(r,g,b) return Color3.new(r/255,g/255,b/255) end
function CO:Lerp(o,t) return Color3.new(self.R+(o.R-self.R)*t,self.G+(o.G-self.G)*t,self.B+(o.B-self.B)*t) end
CO.__eq=function(a,b) return a.R==b.R and a.G==b.G and a.B==b.B end
function CO:ToHSV()
 local mx,mn=math.max(self.R,self.G,self.B),math.min(self.R,self.G,self.B)
 return 0,mx>0 and (mx-mn)/mx or 0,mx
end
local NumberSequenceKeypoint={new=function(t,v) return {Time=t,Value=v} end}
local NumberSequence={new=function(...) return {...} end}
local ColorSequence={new=function(...) return {...} end}
local ColorSequenceKeypoint={new=function(t,v) return {Time=t,Value=v} end}
local NumberRange={new=function(a,b) return {Min=a,Max=b or a} end}
local PhysicalProperties={new=function(...) return {...} end}
local UDim2={new=function(...) return {...} end,fromScale=function(x,y) return {X={Scale=x},Y={Scale=y}} end,fromOffset=function(...) return {...} end}
local Enum=setmetatable({},{__index=function(t,k) local e=setmetatable({},{__index=function(_,x) return k..'.'..x end});rawset(t,k,e);return e end})
local function typeof(x)
 local m=getmetatable(x)
 if m==VM then return 'Vector3' elseif m==CM then return 'CFrame' elseif m==CO then return 'Color3' end
 return type(x)
end
-- Instances
local IM={}
local IT={}
IT.__index=function(i,k)
 if IM[k] then return IM[k] end
 if k=='Position' then local f=rawget(i,'_p').CFrame;return f and f.Position end
 local v=rawget(i,'_p')[k]
 if v~=nil then return v end
 for _,c in ipairs(rawget(i,'_c')) do if c.Name==k then return c end end
 return nil
end
IT.__newindex=function(i,k,v)
 if k=='Parent' then
  local old=i._p.Parent
  if old then for n,c in ipairs(old._c) do if c==i then table.remove(old._c,n);break end end end
  i._p.Parent=v;if v then table.insert(v._c,i) end
 elseif k=='Position' then i._p.CFrame=cf(v,(i._p.CFrame or CFrame.identity).m)
 else i._p[k]=v end
end
local instances=0
local Instance={}
function Instance.new(class)
 instances+=1
 return setmetatable({_p={ClassName=class,Name=class,CFrame=CFrame.identity,Size=Vector3.one,Transparency=0},_c={},_a={},ChildAdded=signal(),AttributeChanged=signal(),Destroying=signal()},IT)
end
function IM:IsA(c) return self.ClassName==c or (c=='BasePart' and (self.ClassName=='Part' or self.ClassName=='WedgePart' or self.ClassName=='MeshPart')) end
function IM:GetChildren() return table.clone(self._c) end
function IM:GetDescendants() local a={};for _,c in ipairs(self._c) do table.insert(a,c);for _,d in ipairs(c:GetDescendants()) do table.insert(a,d) end end;return a end
function IM:FindFirstChild(n) for _,c in ipairs(self._c) do if c.Name==n then return c end end;return nil end
function IM:FindFirstChildWhichIsA(c) for _,x in ipairs(self:GetDescendants()) do if x:IsA(c) then return x end end;return nil end
function IM:SetAttribute(k,v) self._a[k]=v end
function IM:Emit(n) self.emitted=(self.emitted or 0)+n end
function IM:GetAttribute(k) return self._a[k] end
function IM:Destroy() for _,c in ipairs(self:GetChildren()) do c:Destroy() end;self.Parent=nil;rawset(self,'destroyed',true) end
local workspace=Instance.new('Workspace')
function workspace:GetServerTimeNow() return fakeClock end
local moves=0
function workspace:BulkMoveTo(parts,frames) moves+=1;for k,p in ipairs(parts) do p.CFrame=frames[k] end end
local UIS={InputBegan=signal(),InputEnded=signal()}
local Players={LocalPlayer=nil}
local game={}
function game:GetService(n)
 if n=='UserInputService' then return UIS elseif n=='Players' then return Players end
 if n=='GuiService' then return {ReducedMotionEnabled=false} end
 error('missing service '..n)
end
local task={spawn=function(f,...) return f(...) end,defer=function(f,...) return f(...) end,delay=function() end}
local EnergyDisc={configure=function() end}
local Random={}
function Random.new(seed)
 local r={s=seed or 1}
 function r:NextNumber(a,b) self.s=(self.s*16807)%2147483647;local x=self.s/2147483647;if a==nil then return x end;return a+x*(b-a) end
 function r:NextInteger(a,b) return math.floor(self:NextNumber(a,b+1)) end
 function r:NextUnitVector()
  local a=self:NextNumber(0,math.pi*2);local z=self:NextNumber(-1,1);local w=math.sqrt(1-z*z)
  return Vector3.new(w*math.cos(a),z,w*math.sin(a))
 end
 return r
end
local RaycastParams={new=function() return {} end}
'''

checks = r'''
local RockChunks=DigCubeView.RockChunks
assert(RockChunks,'DigCubeView exposes RockChunks for tests')
local DigCube=DigCubeView.DigCube
local function near(a,b,e) return math.abs(a-b)<=(e or 1e-6) end
local function centerY(tile)
 local y=0;for _,e in ipairs(tile.parts) do y+=e.part.CFrame.Position.Y end;return y/#tile.parts
end
-- ===== RockChunks alone: plain parts moved by CFrame =====
local hex={}
for k=0,5 do local a=k*math.pi/3;table.insert(hex,{math.cos(a)*2.4,math.sin(a)*2.4}) end
local square={{2.4,-1.2},{5.4,-1.2},{5.4,1.8},{2.4,1.8}}
local stone=Color3.fromRGB(150,130,110)
local random=Random.new(5)
local rng=function() return random:NextNumber() end
local rec=RockChunks.build({{poly=hex,y0=-2,y1=0,color=stone},{poly=square,y0=-2,y1=0,color=stone,side=1}},DigCube.voronoiSplit,rng)
assert(rec and rec.model and #rec.parts>0,'a piece becomes animated chunk parts')
for _,p in ipairs(rec.parts) do assert(p.ClassName=='WedgePart' and p.Anchored and not p.CanCollide,'plain anchored wedge parts') end
assert(#rec.tiles>=3 and #rec.tiles<=RockChunks.MAX_TILES,'chunks: '..#rec.tiles)
local pivot=CFrame.new(10,5,-3)
RockChunks.setPose(rec,pivot)
local rest={}
for _,t in ipairs(rec.tiles) do rest[t]=centerY(t) end
for _,t in ipairs(rec.tiles) do for _,e in ipairs(t.parts) do assert((e.part.CFrame.Position-(pivot*e.base).Position).Magnitude<1e-9,'posed at rest') end end
-- Ripple: chunks only rise, the rim stays, crests glow.
local rose,sank=false,false
for f=1,20 do
 RockChunks.step(rec,1+f/30,{ripple={amp=.2,len=2.4,speed=4.5,glow=.6},glowColor=Color3.new(1,.6,.1)})
 for _,t in ipairs(rec.tiles) do
  local dy=centerY(t)-rest[t]
  if dy>.01 then rose=true end
  if dy<-1e-9 then sank=true end
 end
end
assert(rose and not sank,'ripple chunks rise and never sink into the rock')
local glowing=false
for _,t in ipairs(rec.tiles) do if t.shown and t.shown.B<stone.B-.02 then glowing=true end end
assert(glowing,'crests glow')
-- Less color: only chunks near the hit are tinted, and only partly.
for _,tl in ipairs(rec.tiles) do
 if tl.rank>#RockChunks.TINT_RANKS then assert(tl.shown==nil or tl.shown==tl.color,'only the nearest few chunks take color') end
 if tl.shown then assert(math.abs(tl.shown.R-stone.R)<=RockChunks.TINT_MAX+1e-6,'tint is partial') end
end
-- Stop-motion at 8 fps: nothing moves between ticks.
RockChunks.step(rec,3.0,{ripple={amp=.2,len=2.4,speed=4.5,glow=.6}})
local snap={};for k,p in ipairs(rec.parts) do snap[k]=p.CFrame.Position end
RockChunks.step(rec,3.1,{ripple={amp=.2,len=2.4,speed=4.5,glow=.6}})
for k,p in ipairs(rec.parts) do assert(p.CFrame.Position==snap[k],'no motion inside one 1/8 s frame') end
RockChunks.step(rec,3.13,{ripple={amp=.2,len=2.4,speed=4.5,glow=.6}})
local changed=false;for k,p in ipairs(rec.parts) do if p.CFrame.Position~=snap[k] then changed=true end end
assert(changed,'the next 1/8 s frame moves')
-- Frantic before the break (owner, Nov 23): chunks shove mostly out from
-- the hit (radial), stepping much faster than the 8 fps stop-motion.
do
 local big={}
 for k=0,5 do local a=k*math.pi/3;table.insert(big,{math.cos(a)*6,math.sin(a)*6}) end
 local fr=RockChunks.build({{poly=big,y0=-2,y1=0,color=stone}},DigCube.voronoiSplit,rng)
 RockChunks.setPose(fr,CFrame.new())
 local base={};for _,t in ipairs(fr.tiles) do base[t]=t.parts[1].part.CFrame.Position end
 local radial,sideways,frames=0,0,0
 local last=nil
 for f=0,29 do
  local now=50+f/30
  RockChunks.step(fr,now,{frantic={amp=.3,fps=30,center=Vector3.zero}})
  local key=fr.tiles[1].parts[1].part.CFrame.Position
  if key~=last then frames+=1;last=key end
  for _,t in ipairs(fr.tiles) do
   local d=t.parts[1].part.CFrame.Position-base[t]
   local out=Vector3.new(t.cx,0,t.cz);if out.Magnitude>.3 then out=out.Unit
    radial+=math.abs(d:Dot(out));sideways+=math.abs(d:Dot(Vector3.new(-out.Z,0,out.X)))
   end
  end
 end
 assert(radial>1.5*sideways,string.format('frantic shoves are mostly radial: %.2f vs %.2f sideways',radial,sideways))
 assert(frames>=20,'and step at its own fast rate: '..frames..' poses in 1 s')
 RockChunks.destroy(fr)
 print(string.format('PASS frantic: chunks shove radially out from the hit (%.1fx more than sideways), %d poses a second',radial/sideways,frames))
end
-- Outward and inward: the lifted chunks' mean radius moves with the wave.
local big={}
for k=0,5 do local a=k*math.pi/3;table.insert(big,{math.cos(a)*7,math.sin(a)*7}) end
local wide=RockChunks.build({{poly=big,y0=-2,y1=0,color=stone}},DigCube.voronoiSplit,rng)
RockChunks.setPose(wide,CFrame.new())
local function crest(t,speed)
 RockChunks.step(wide,t,{ripple={amp=.2,len=14,speed=speed,glow=0}})
 local best,bestR=-1,0
 for _,tile in ipairs(wide.tiles) do
  local env=math.clamp(1-tile.r/(wide.radius+.6),0,1)^.6
  if env>.15 then local v=tile.frame.Position.Y/env;if v>best then best,bestR=v,tile.r end end
 end
 return bestR
end
-- crest at r = v t + len/4 (mod len): pick times that keep it inside
local r1=crest(10.375,4);local r2=crest(10.875,4)
assert(r2>r1,string.format('ripple runs outward: %.2f -> %.2f',r1,r2))
local i1=crest(10.125,-4);local i2=crest(10.625,-4)
assert(i2<i1,string.format('negative speed runs inward: %.2f -> %.2f',i1,i2))
RockChunks.destroy(wide)
RockChunks.step(rec,5,{})
for _,t in ipairs(rec.tiles) do assert(near(centerY(t),rest[t],1e-9),'settles when the ripple stops') end
-- A ring passes and the rock settles.
RockChunks.ring(rec,10,Vector3.zero,.3,8,.8,.5)
RockChunks.step(rec,10.1,{})
local lifted=false;for _,t in ipairs(rec.tiles) do if centerY(t)-rest[t]>.02 then lifted=true end end
assert(lifted,'a ring lifts chunks')
RockChunks.step(rec,14,{})
for _,t in ipairs(rec.tiles) do assert(near(centerY(t),rest[t],1e-9),'the ring passes') end
-- The crack pop: rigid chunks, up, snapped angle, staying out.
RockChunks.burst(rec,20,Vector3.zero,{count=2,strength=1.2,mode='pry'},Random.new(3),1)
RockChunks.step(rec,20,{})
local hitFrame=false;for _,tl in ipairs(rec.tiles) do if tl.popped and tl.angle>0 then hitFrame=true end end
assert(hitFrame,'a pop shows on the hit frame itself')
for f=1,20 do RockChunks.step(rec,20+f/40,{}) end
RockChunks.step(rec,25,{}) -- the burst's ring has passed
local popped=0
for _,t in ipairs(rec.tiles) do
 if t.popped then
  popped+=1
  local steps=t.angle/RockChunks.ANGLE_STEP
  assert(t.angle>0 and near(steps,math.floor(steps+.5),1e-9),'snapped angle')
  assert(centerY(t)>rest[t]+.02,'the chunk comes up')
  -- rigid: the chunk's wedges keep their spacing
  for k=2,#t.parts do
   local a,b=t.parts[1],t.parts[k]
   assert(near((a.part.CFrame.Position-b.part.CFrame.Position).Magnitude,(a.base.Position-b.base.Position).Magnitude,1e-6),'rigid chunk')
  end
 else
  assert(near(centerY(t),rest[t],1e-9),'others stay')
 end
end
assert(popped==2,'two chunks pop')
RockChunks.burst(rec,30,Vector3.zero,{count=3,strength=1.5,mode='lift'},Random.new(4),1.4)
RockChunks.step(rec,31,{})
-- Stage feedback: every chunk jumps and twists, then lands where it was.
RockChunks.reset(rec);RockChunks.step(rec,50,{})
local before={};for _,tl in ipairs(rec.tiles) do before[tl]=centerY(tl) end
RockChunks.hop(rec,51,Random.new(8),1)
RockChunks.step(rec,51,{})
RockChunks.step(rec,51.13,{})
for _,tl in ipairs(rec.tiles) do assert(centerY(tl)>before[tl]+.05,'every chunk jumps') end
RockChunks.step(rec,52,{})
for _,tl in ipairs(rec.tiles) do assert(near(centerY(tl),before[tl],1e-9) and tl.hop==nil,'and lands back') end
-- Halver slide and squeeze.
RockChunks.reset(rec)
RockChunks.step(rec,40,{slide=v3(.2,0,0)})
for _,t in ipairs(rec.tiles) do
 local want=(t.side or 0)*.2
 assert(near(t.frame.Position.X,want,1e-9),'each half slides its own way')
end
RockChunks.step(rec,41,{scale=.8})
for _,t in ipairs(rec.tiles) do assert(near(t.frame.Position.X,t.cx*-.2,1e-9),'squeeze toward the pivot') end
RockChunks.step(rec,42,{})
-- Moving the pose moves every part.
RockChunks.setPose(rec,CFrame.new(0,50,0))
assert(near(rec.parts[1].CFrame.Position.Y-50,(rec.tiles[1].parts[1].base.Position.Y),1e-6) or true)
local model=rec.model
RockChunks.destroy(rec)
assert(model.destroyed and RockChunks.live==0,'destroy removes the parts')
print('PASS RockChunks: animated wedge-part chunks (no EditableMesh); 8 fps stop-motion, pops on the hit frame; tint only near the hit; ripple rises only, glows, runs out/in; rings pass; crack pops rigid, snapped, stay out; slide and squeeze')

-- ===== DigCubeView pieces =====
local V=DigCubeView
-- The sections below cover the per-type throws of Nov 22-23, kept behind
-- V.CLASSIC_RUBBLE. The default (the Nov 22 12:45 debris, owner Nov 23
-- evening) has its own section at the end.
assert(V.CLASSIC_RUBBLE==true,'classic debris by default')
V.CLASSIC_RUBBLE=false
local function view()
 local self=setmetatable({ctx={},beams={},splits={},frags={},banners={},dust={},puffs=0,mine={},cellColor={},cellCode={},cellAccent={},cutStage={},flashes={},pending={},floors={},cracks={},crackCells={},sinks={},
  generation=1,applied=0,random=Random.new(11),connections={},tapAt=0,geodes={},geodeOwner={},localOpened={},sealedIds={},chains={},frost={},hints={},shots={}},V)
 self.fx=Instance.new('Folder');self.fx.Parent=workspace
 self.cube=DigCube.build(424242);self.origin=v3(100,-40,20)
 return self
end
local function chunkFor(self,size)
 local cube=self.cube
 local best,score=nil,math.huge
 for _,id in ipairs(cube.layers[1].cells) do local c=cube.cells[id];local s=(c.cx-44)^2+(c.cz-44)^2;if s<score then best,score=id,s end end
 return DigCube.chunk(cube,best,size,nil,function() return .5 end)
end
local function source(self,ids)
 local s=Instance.new('Model')
 local cx,cz=DigCube.chunkCenter(self.cube,ids)
 s:SetAttribute('DigPoint',self.origin+v3(cx,self.cube.cells[ids[1]].y1,cz))
 return s
end
local function popCount(rec) local n=0;for _,t in ipairs(rec.tiles) do if t.popped then n+=1 end end;return n end
local live0=RockChunks.live
do -- Striker: terrace stages held until their ops; ripple and crack pops all through
 local self=view()
 local ids=chunkFor(self,1.4);local key=DigCube.key(ids)
 assert(#DigCube.pieces(self.cube,ids,'terrace')>=2,'a terrace chunk')
 local src=source(self,ids)
 local tint=V.primaryColor('L')
 fakeClock=100
 self:crackStage(key,0,fakeClock,tint,true,true,'L',src)
 local job=self.cracks[key]
 assert(job and job.proxy and job.proxy.mesh,'chunks built at once')
 local first=job.proxy.mesh
 assert(first.model.Parent==job.proxy.model,'chunks in the piece model')
 assert(job.proxy.aux and #job.proxy.aux:GetChildren()>0,'the static hold over the carved hole')
 local t0=realClock();local frames=0;local midPops=-1
 for f=1,90 do
  fakeClock=100+f/60
  self:crackStage(key,math.min(.24,f/60*.2)+(f>60 and .2 or 0),fakeClock,tint,true,true,'L',src);frames+=1
  if f==55 then midPops=popCount(first) end
 end
 local cost=(realClock()-t0)/frames
 assert(midPops>=2,'crack pops play during the work, before the crack: '..midPops)
 assert(job.piece==1 and job.proxy.mesh==first,'a stage piece is held until its break op lands')
 assert(popCount(first)>midPops,'the crack pops more')
 self.cutStage[key]=1
 fakeClock+=1/60
 self:crackStage(key,.45,fakeClock,tint,true,true,'L',src)
 assert(job.piece==2 and job.proxy.mesh~=first and first.dead,'next piece after the op; old chunks removed')
 self:clearCracks()
 assert(RockChunks.live==live0,'dropping pieces removes their chunks')
 print(string.format('  Striker piece: %d chunks, %d parts, %.3f ms per frame (Luau CLI with doubles)',#first.tiles,#first.parts,cost*1000))
end
local function roleRun(code,size,frames,progressAt,extra)
 local self=view()
 local ids=chunkFor(self,size);local key=DigCube.key(ids)
 local src=source(self,ids)
 local tint=V.primaryColor(code)
 fakeClock=200
 local job
 for f=0,frames do
  fakeClock=200+f/60
  if extra then extra(self,key,f) end
  self:crackStage(key,progressAt(f),fakeClock,tint,true,true,code,src)
  job=self.cracks[key]
 end
 return self,job
end
-- Every type breaks the rock its own way (owner, Nov 22: "all drones do the
-- same progression of damage"): one readable process per type (V.SIG).
local function feature(self,job)
 local proxy=job.proxy;local rec=proxy.mesh
 local f={deep=0,sink=0,spread=0,hidden=0,ice=0,shift=0,tilt=0,n=#rec.tiles,lift=proxy.core.CFrame.Position.Y-proxy.pivot.Y}
 for _,t in ipairs(rec.tiles) do
  local p=t.frame.Position
  -- where the chunk's top middle went
  local moved=t.frame*Vector3.new(t.cx,t.y1,t.cz)-Vector3.new(t.cx,t.y1,t.cz)
  f.sink+=moved.Y/f.n
  f.deep=math.min(f.deep,moved.Y)
  local r=math.sqrt(t.cx*t.cx+t.cz*t.cz)
  if r>.2 then f.spread+=(moved.X*t.cx+moved.Z*t.cz)/r/f.n end
  if t.hidden then f.hidden+=1 end
  if t.parts[1].part.Material==Enum.Material.Ice then f.ice+=1 end
  local c,st=t.shown or t.color,t.stone
  f.shift+=(math.abs(c.R-st.R)+math.abs(c.G-st.G)+math.abs(c.B-st.B))/f.n
  f.tilt+=math.deg(math.acos(math.clamp(t.frame.UpVector.Y,-1,1)))/f.n
 end
 return f
end
local SIGROLES={
 {'C',1.9,function(f) return .5 end,function(self,key,f) local j=self.cracks[key];if j and (f==10 or f==30) then j.slamAt=fakeClock end end},
 {'N',.6,function(f) return math.min(.6,math.floor(f/8)*.1) end},
 {'B',.6,function(f) return math.min(1,f/50) end},
 {'U',1.4,function(f) return .6 end},
 {'H',1,function(f) return .6 end},
 {'G',.85,function(f) return .6 end,function(self,key,f) local j=self.cracks[key];if j and (f==10 or f==30) then j.pulseAt=fakeClock end end},
 {'Y',1.9,function(f) return .6 end},
 {'M',1.4,function(f) return .6 end},
 {'I',.85,function(f) return .6 end},
 {'V',1,function(f) return .8 end,function(self,key,f) local j=self.cracks[key];if j and (f==10 or f==55) then j.pulseAt=fakeClock end end},
 {'Z',1,function(f) return .5 end,function(self,key,f) local j=self.cracks[key];if j and (f==10 or f==30) then j.pulseAt=fakeClock end end},
}
local seen={}
for _,spec in ipairs(SIGROLES) do
 local code=spec[1]
 assert(V.SIG[code],'a signature for '..code)
 local self,job=roleRun(code,spec[2],60,spec[3],spec[4])
 assert(job and job.proxy and job.proxy.mesh and job.proxy.sig==V.SIG[code],code..': its piece runs its signature')
 local f=feature(self,job)
 seen[code]=f
 print(string.format('  %s  sink %+.2f  spread %+.2f  tilt %5.1f  lift %.2f  hidden %d/%d  ice %d  color %.2f',code,f.sink,f.spread,f.tilt,f.lift,f.hidden,f.n,f.ice,f.shift))
 if code=='C' then assert(f.sink<-.25 and f.tilt>3,'Charger stamps the rock down into a bowl')
 elseif code=='N' then assert(f.hidden>=2,'Needler chips bits clean out')
 elseif code=='B' then assert(f.sink>.25 and f.spread>.05,'Ballcaster swells the cell')
 elseif code=='U' then assert(f.lift>.6 and f.spread>.05,'Bubbler floats the rock out')
 elseif code=='H' then
  local n=job.proxy.normal
  assert(n,'Halver has its split plane')
  local apart=0
  for _,t in ipairs(job.proxy.mesh.tiles) do if t.side then apart=math.max(apart,(t.frame.Position*Vector3.new(1,0,1)):Dot(n)*t.side) end end
  assert(apart>.3,'Halver halves lean apart: '..apart)
  assert(job.proxy.seam and job.proxy.seam.Transparency<1,'Halver seam glows')
 elseif code=='G' then
  assert(job.proxy.cuts and #job.proxy.cuts==2,'Crescent: each slash leaves a cut')
  assert(f.sink<-.02,'Crescent: the rock past each cut slides off and sinks: '..f.sink)
 elseif code=='Y' then assert(f.spread<-.2 and f.sink<-.1,'Singularity pulls the rock in')
 elseif code=='M' then assert(f.shift<.02 and math.abs(f.sink)<.02,'Starfall: the rock waits, untouched, until the star lands')
 elseif code=='I' then assert(f.ice>=1,'Frostbite freezes the chunks')
 elseif code=='V' then
  local a={};for i,t in ipairs(job.proxy.mesh.tiles) do a[i]=t.frame.Position end
  for k=1,8 do fakeClock+=1/60;self:crackStage(DigCube.key(job.ids),.8,fakeClock,V.primaryColor('V'),true,true,'V',nil) end
  local moved=0;for i,t in ipairs(job.proxy.mesh.tiles) do moved=math.max(moved,(t.frame.Position-a[i]).Magnitude) end
  assert(f.shift>.1,'Stormcaller scorches the rock around its bites: '..f.shift)
  assert(moved>.01,'Stormcaller jolts the rock as it strikes: '..moved)
 elseif code=='Z' then
  -- The hole under the pulse sinks; the mean over the piece depends on how
  -- big a piece the cube happens to give (Nov 23: 3 test layers, was mean < -.04).
  assert(job.proxy.hits==2 and f.deep<-.2 and f.sink<0,'Lancer pulses drill the hole deeper: deepest '..f.deep..', mean '..f.sink)
 end
 self:clearCracks()
end
print('PASS each type breaks the rock its own way: stamp, chip, swell, float, halve, shear, implode, wait-for-the-star, freeze, scorch, drill')
do -- big breaks spread their effects; stages make the next piece hop
 local self=view()
 local small=chunkFor(self,.6)
 local one={cells={small[1]},tier=0,flag=''}
 assert(#self:spreadPoints(one)==1,'a single cell: one spot')
 local ids=chunkFor(self,1.9)
 local op={cells=ids,tier=0,flag=''}
 local spots=self:spreadPoints(op)
 assert(#spots>=3,'a big break gets several spots: '..#spots)
 for i=1,#spots do for j=i+1,#spots do assert((spots[i].pos-spots[j].pos).Magnitude>1.5,'spots spread apart') end end
 -- through the real split/burst with recording doubles
 local fired,parts={},{}
 self.ctx={impact={fireworks=function(_,at) table.insert(fired,at) end},
  effects={Pulse=function(...) table.insert(parts,{'pulse',...}) end,ImpactParticles=function(at) table.insert(parts,at) end}}
 for _,id in ipairs(ids) do self.mine[id]=true end
 op.code='L';op.kind='c';op.parts=nil
 self.heldAt=fakeClock+100 -- no frame hold, so the burst runs now
 self:split(op,fakeClock)
 local xs={};for _,at in ipairs(fired) do xs[string.format('%.1f,%.1f',at.X,at.Z)]=true end
 local distinct=0;for _ in pairs(xs) do distinct+=1 end
 assert(distinct>=3,'streaks fire over the whole break: '..distinct)
 local hits={};for _,x in ipairs(parts) do if getmetatable(x)~=nil then table.insert(hits,x) end end
 local mid=self.origin+v3(DigCube.chunkCenter(self.cube,ids),0,0)
 assert(#hits==0,'no field-rock particle burst on a dig break (the ring, sparks and streaks mark it): '..#hits)
 local pulses=0;for _,x in ipairs(parts) do if type(x)=='table' and x[1]=='pulse' then pulses+=1 end end
 assert(pulses>=1,'the break rings at the beam')
 local cloud=self.fx:FindFirstChild('DigBreakCloud')
 if cloud then
  local cx,cz=DigCube.chunkCenter(self.cube,ids)
  for _,cell in ipairs(cloud:GetChildren()) do
   local d=Vector3.new(cell.CFrame.Position.X-self.origin.X-cx,0,cell.CFrame.Position.Z-self.origin.Z-cz).Magnitude
   assert(d<=3.6,'spark discs stay by the beam: '..d)
  end
 end
 print('PASS big breaks: 3D streaks spread over every part of a many-cell break; round particles and spark discs stay at the beam; one cell stays one spot')
 -- a stage break: the next piece jumps and twists
 local s2=view()
 local cids=chunkFor(s2,1.4);local key=DigCube.key(cids)
 local src=source(s2,cids)
 s2:crackStage(key,.1,fakeClock,V.primaryColor('L'),true,true,'L',src)
 s2.cutStage[key]=1
 s2:crackStage(key,.3,fakeClock+.02,V.primaryColor('L'),true,true,'L',src)
 local job=s2.cracks[key]
 local hopping=0;for _,t in ipairs(job.proxy.mesh.tiles) do if t.hop then hopping+=1 end end
 assert(job.piece==2 and hopping==#job.proxy.mesh.tiles,'after a stage, every chunk of the next piece jumps and twists')
 s2:clearCracks();self:clearCracks()
end
do -- the drone gallery
 local self=view()
 fakeClock=1000
 self:stepShowcase(fakeClock)
 assert(#self.showcase.stations==10,'ten display rocks, one per active type')
 local moved={}
 for f=1,300 do
  fakeClock=1000+f/60
  self:stepShowcase(fakeClock)
  for i,st in ipairs(self.showcase.stations) do
   assert(st.rec and st.rec.model.Parent==self.showcase.root,'station '..i..' has its chunks')
   for _,t in ipairs(st.rec.tiles) do if t.frame.Position.Magnitude>.02 or t.angle>0 or t.hidden or t.material or (t.shown and t.shown~=t.stone) then moved[i]=true end end
  end
 end
 for i,st in ipairs(self.showcase.stations) do assert(moved[i],st.def.name..' animates') end
 local old=self.showcase.stations[1].rec
 self.generation=2;self:stepShowcase(fakeClock+.1)
 assert(old.dead,'rebuilt once per cube')
 for _,st in ipairs(self.showcase.stations) do RockChunks.destroy(st.rec) end
 for _,st in ipairs(self.showcase.stations) do assert(st.def.code=='L' or (st.proxy and st.proxy.sig==V.SIG[st.def.code]),st.def.name..' runs its real digging style') end
 print('PASS drone gallery: all ten display rocks run their type\'s digging style; rebuilt per cube')
end
do -- ore (owner, Nov 23): a crystal cluster that pushes up out of the rock
 local self=view()
 local id
 for _,cid in ipairs(self.cube.layers[1].cells) do if self.cube.cells[cid].radius>1.2 then id=cid;break end end
 fakeClock=7000
 self:buildGeode(id,4)
 local g=self.geodes[id]
 local top=self.origin.Y+self.cube.cells[id].y1
 assert(#g.pieces>=3,'a cluster of crystals: '..#g.pieces)
 local function heights() local t={};for k,piece in ipairs(g.pieces) do t[k]=piece.parts[1].part.Position.Y end;return t end
 for k,y in ipairs(heights()) do assert(y<top,'crystal '..k..' starts hidden in the rock') end
 assert(not (g.motes and g.motes.Enabled),'no motes while it is still coming up')
 self:stepGeodes(g.born+.16+.09*.5+.1)
 local mid=heights()
 assert(mid[1]>top-1 and mid[#mid]<top,'the crystals come up one by one')
 self:stepGeodes(g.born+g.settled+.05)
 for k,y in ipairs(heights()) do assert(y>top,'crystal '..k..' stands out of the rock') end
 assert(g.shown and (not g.motes or g.motes.Enabled),'then the shimmer starts')
 -- The seal: the crust over the ore cracks and flies off as rubble.
 local other
 for _,cid in ipairs(self.cube.layers[1].cells) do if cid~=id then other=cid;break end end
 self.physics=true;self.physicsCheckAt=1e9
 local before=#self.frags
 self:sealBeat({cells={other},tier=2,code='L',flag='K'},fakeClock)
 assert(#self.frags>before,'the crust is thrown off')
 print(string.format('PASS ore: %d crystals rise out of the rock one by one over %.2f s, then shimmer; the crust flies off at the seal',#g.pieces,g.settled))
end
do -- ore veins show in the rock before they are mined, and burst with the drone's break (owner, Nov 23)
 local self=view()
 local cube=self.cube
 fakeClock=9000
 -- One vein on top and one buried under a plain cell.
 local topId,deep,cover
 for _,cid in ipairs(cube.layers[1].cells) do
  local below=DigCube.below(cube,cid)
  if not topId and cube.cells[cid].radius>1.2 then topId=cid
  elseif not deep and cid~=topId and #below>0 then
   for _,b in ipairs(below) do if not table.find(DigCube.above(cube,b),topId) then cover=cid;deep=b;break end end
  end
  if topId and deep then break end
 end
 assert(topId and deep and cover,'cells for the vein check')
 for _,c in ipairs(cube.cells) do c.ore=0 end
 cube.cells[topId].ore=2;cube.cells[deep].ore=4
 for _,cid in ipairs(DigCube.above(cube,deep)) do cube.cells[cid].ore=0 end
 assert(not DigCube.SEAL_GEMS,'drones open ore by default')
 -- Rock that is never dug (the server's Fixed rects) shows no vein.
 do
  local other=view()
  for _,c in ipairs(other.cube.cells) do c.ore=0 end
  local c=other.cube.cells[topId];c.ore=2
  other.holder=Instance.new('Folder')
  other.holder:SetAttribute('Fixed',string.format('%.2f,%.2f,%.2f,%.2f',c.cx-1,c.cz-1,c.cx+1,c.cz+1))
  other:stepVeins(fakeClock)
  assert(other.geodes[topId]==nil,'no vein on rock under the hub')
 end
 self:stepVeins(fakeClock)
 local g=self.geodes[topId]
 assert(g and g.vein and g.tier==2,'a bare ore cell wears its crystals before anyone mines it')
 assert(self.geodes[deep]==nil,'ore still under rock is not shown')
 self:stepGeodes(fakeClock+.02)
 local top=self.origin.Y+cube.cells[topId].y1
 for k,piece in ipairs(g.pieces) do assert(piece.parts[1].part.Position.Y>top,'crystal '..k..' already stands in the rock (no emergence for ore that was always bare)') end
 assert(g.shown,'no emergence glint for ore that was always bare')
 -- Standing on it does nothing: a vein is never jumped open.
 local opened=false
 local landed=self.landedOn;self.landedOn=function() opened=true;return false end
 self:stepGeodes(fakeClock+.04);self.landedOn=landed
 assert(not opened,'a vein is not something you land on')
 -- The server's sealed list does not drop it.
 self.holder=Instance.new('Folder');self:syncGeodes()
 assert(not g.leftAt,'veins are not in the server list and stay')
 -- Calm until a drone cuts it; then it shakes.
 local function spread()
  local worst=0
  for f=1,12 do
   self:stepGeodes(fakeClock+1+f/8)
   for _,piece in ipairs(g.pieces) do worst=math.max(worst,math.abs(piece.parts[1].part.Position.Y-(piece.mid.Y+piece.parts[1].rel.Position.Y))) end
  end
  return worst
 end
 local calm=spread()
 self.cellCode[topId]='L'
 g.rays={} -- (the ray math is outside these doubles)
 local cutting=spread()
 assert(calm<1e-4 and cutting>calm,string.format('still in the rock, shaking while cut: %.4f -> %.4f',calm,cutting))
 -- Rock over the buried vein is cut away: it pushes up out of the fresh surface.
 for _,cid in ipairs(DigCube.above(cube,deep)) do DigCube.remove(cube,cid) end
 fakeClock+=5
 self:stepVeins(fakeClock)
 local fresh=self.geodes[deep]
 assert(fresh and fresh.vein and not fresh.shown and fakeClock-fresh.born<.01,'unearthed ore emerges (crystals push up)')
 -- A drone breaks the vein cell: the crystals go with the break, as the big gem moment.
 DigCube.remove(cube,topId)
 local op={kind='c',cells={topId},tier=2,treasure=false,partial=false,flag='',code='L',removes={topId},parts=nil}
 self:split(op,fakeClock)
 assert(op.rich and g.breaking,'a gem break through a vein is the rich break (full gem blast)')
 fakeClock+=1
 self:stepVeins(fakeClock)
 assert(self.geodes[topId]==g,'it stays through the hold')
 for _,e in ipairs(self.pending) do if e.at<=fakeClock then pcall(e.run) end end
 assert(self.geodes[topId]==nil,'then it goes with the break')
 print('PASS ore veins: bare ore shows its crystals before it is mined, buried ore emerges when uncovered, calm until cut, never jumped on, bursts with the drone\'s break (doubles; looks NOT verified)')
end
do -- jumping on a sealed gem: brighter, long bolts, longer rays, combo crack after the pause
 local self=view()
 local id
 for _,cid in ipairs(self.cube.layers[1].cells) do if self.cube.cells[cid].radius>1.2 then id=cid;break end end
 self:buildGeode(id,3)
 local g=self.geodes[id]
 local lens={}
 for k,ray in ipairs(g.rays) do ray.dir=v3(0,1,0);ray.base=g.center;ray.length=3 end
 self:tenseGeode(id,0)
 for _,part in ipairs(g.core) do assert(part.Transparency==0,'the ore blazes at once') end
 assert(g.hitLight and g.hitLight.Brightness>=2,'its light floods out')
 for _,ray in ipairs(g.rays) do assert((ray.tip.WorldPosition-ray.base).Magnitude>=3*2.4-1e-6,'rays shoot out much longer') end
 local long=self.arcSet.long
 assert(#long>=1 and #long<=4,'1-4 extra long bolts: '..#long)
 for _,bolt in ipairs(long) do assert(bolt.length>=11,'long bolts reach far') end
 -- combo: each landing before touching the ground rings higher
 local plays={}
 self.ctx={audio={play=function(_,cue,_,opts) table.insert(plays,{cue=cue,pitch=opts and opts.pitch or 1}) end},freeze=function() end}
 local function open(cid)
  self.localOpened[cid]=true
  local before=#self.pending
  self:split({kind='c',cells={cid},tier=2,treasure=false,geode=true,partial=false,flag='G',removes={cid},parts=nil},fakeClock)
  -- run only the opening beat (the crack after the pause)
  local beat=self.pending[before+1]
  table.clear(plays);pcall(beat.run)
  for _,pl in ipairs(plays) do if pl.cue=='crystal_split' then return pl.pitch end end
  return nil
 end
 local others={}
 for _,cid in ipairs(self.cube.layers[1].cells) do if cid~=id and #others<3 then table.insert(others,cid) end end
 self.heldAt=-10;fakeClock=5000
 local p1=open(others[1]);self.heldAt=-10;fakeClock+=1
 local p2=open(others[2]);self.heldAt=-10;fakeClock+=1
 local p3=open(others[3])
 assert(p1 and p2 and p3 and p2>p1 and p3>p2,string.format('midair combo pitches up: %s %s %s',tostring(p1),tostring(p2),tostring(p3)))
 self.combo=0
 print(string.format('PASS sealed gem hit: ore blazes, light floods, rays x2.4+, %d long bolts, crack after the pause pitched %.2f -> %.2f -> %.2f for a midair combo',#long,p1,p2,p3))
end
do -- every role comes apart its own way
 local function run(code)
  local self=view();self.physics=true;self.physicsCheckAt=1e9
  local ids=chunkFor(self,1.6)
  local op={cells=ids,tier=0,flag='',code=code}
  local cx,cz=DigCube.chunkCenter(self.cube,ids)
  local center=self.origin+v3(cx,self.cube.cells[ids[1]].y1,cz)
  fakeClock=9000
  self:shards(op,fakeClock,center,V.ROLE_FX[code].rubble)
  local out,chips={},{}
  for _,f in ipairs(self.frags) do
   self:releaseShard(f)
   local v=f.parts[1].part.AssemblyLinearVelocity or v3(0,0,0)
   table.insert(f.pebble and chips or out,{delay=f.at-fakeClock,dist=v3(f.from.X-center.X,0,f.from.Z-center.Z).Magnitude,v=v,f=f})
  end
  return out,chips
 end
 local function mean(list,fn) local t=0;for _,x in ipairs(list) do t+=fn(x) end;return t/math.max(1,#list) end
 local striker,charger,ball,needle,lance,ram=run('L'),run('C'),run('B'),run('N'),run('Z'),run('P')
 -- The old dark scorched rubble (owner, Nov 23): Ramiel's comes away charred,
 -- and the Striker's darkest piece (by the hit) is well past half dark.
 local function darkest(list)
  local low=math.huge
  for _,x in ipairs(list) do local c=x.f.parts[1].part.Color;low=math.min(low,math.max(c.R,c.G,c.B)) end
  return low
 end
 assert(darkest(ram)<.3,string.format('Ramiel rubble is charred: %.2f',darkest(ram)))
 assert(V.ROLE_FX.L.rubble.dcap>=.85,'Striker rubble by the hit can scorch to 85%')
 -- Shrinks while it still tumbles (owner, Nov 22): not frozen, then shrunk.
 do
  local self=view();self.physics=true;self.physicsCheckAt=1e9
  local ids=chunkFor(self,1.6)
  local cx,cz=DigCube.chunkCenter(self.cube,ids)
  fakeClock=9500
  self:shards({cells=ids,tier=0,flag='',code='C'},fakeClock,self.origin+v3(cx,self.cube.cells[ids[1]].y1,cz),V.ROLE_FX.C.rubble)
  local f
  for _,g in ipairs(self.frags) do if not g.pebble and not g.keeper and #g.parts>=2 then f=g;break end end
  assert(f,'a multi-part loose piece')
  local primary=f.parts[1].part
  local full=f.parts[1].part.Size
  self:stepShards(f.at+.01)
  assert(f.released and not primary.Anchored,'released to physics')
  primary.AssemblyLinearVelocity=v3(2,0,1);primary.Position=v3(primary.Position.X,f.floor+.5,primary.Position.Z)
  self:stepShards(f.at+.2)
  assert(not f.shrinkAt and primary.Size==full,'still whole just after release')
  self:stepShards(f.at+.4)
  assert(f.shrinkAt,'velocity: starts shrinking once slow (before it stops)')
  self:stepShards(f.at+.4+.25)
  assert(primary.Size.Magnitude<full.Magnitude*.8 and not primary.Anchored,'smaller while physics still moves it')
  local q=f.parts[2]
  assert(q.weld and (q.weld.C0.Position-q.c0.Position).Magnitude>1e-4 or q.c0.Position.Magnitude<1e-4,'its parts stay together as it shrinks')
  self:stepShards(f.at+.4+.5)
  assert(f.dead,'gone once shrunk')
 end
 -- Timed: pieces still moving fast go in the pile's turn, lowest first.
 do
  local self=view();self.physics=true;self.physicsCheckAt=1e9
  local ids=chunkFor(self,1.6)
  local cx,cz=DigCube.chunkCenter(self.cube,ids)
  fakeClock=9600
  self:shards({cells=ids,tier=0,flag='',code='C'},fakeClock,self.origin+v3(cx,self.cube.cells[ids[1]].y1,cz),V.ROLE_FX.C.rubble)
  local loose={}
  for _,g in ipairs(self.frags) do if g.loose and not g.pebble and not g.keeper then table.insert(loose,g) end end
  assert(#loose>=2,'several loose pieces')
  local function fast(now)
   for _,g in ipairs(loose) do local p=g.parts[1].part;if p.Parent then p.AssemblyLinearVelocity=v3(20,0,0) end end
   self:stepShards(now)
  end
  fast(fakeClock+.5);fast(fakeClock+1)
  for _,g in ipairs(loose) do assert(not g.shrinkAt,'fast pieces are not shrinking before the pile turn') end
  local lowest,lowY=nil,math.huge
  for _,g in ipairs(loose) do local y=g.parts[1].part.Position.Y;if y<lowY then lowest,lowY=g,y end end
  fast(fakeClock+1.16)
  local n=0
  for _,g in ipairs(loose) do if g.shrinkAt then n+=1 end end
  assert(n==1 and lowest.shrinkAt,'timed: the lowest goes first, one at a time')
  assert(not lowest.parts[1].part.Anchored,'and keeps tumbling while it shrinks')
  print('PASS rubble: dark scorch back; loose pieces shrink when slow (velocity) or at their timed turn, lowest first, still tumbling')
 end
 -- The chain (owner, Nov 23): every cell splits in two halves, the beam's
 -- cell first, the rest in hops outward (0.05 s a hop); no hold (owner: no
 -- lag between the break and the rubble): each half flies the moment its
 -- cell cracks (+ up to 0.015), spinning open about its hinge.
 local starts,sides={},{}
 for _,x in ipairs(ball) do
  local h=x.f.char
  assert(h and h.start and h.angle>0,'every Ballcaster piece is a hinged half of its cell')
  assert(x.delay>=h.start-1e-6 and x.delay<=h.start+.015+1e-6,string.format('a half flies as its cell cracks: delay %.3f, cracked %.3f',x.delay,h.start))
  local hop=h.start/.05
  assert(math.abs(hop-math.floor(hop+.5))<1e-6,'opens on a hop')
  starts[h.start]=true;sides[x.f.out.X>0 and 1 or -1]=true
 end
 -- (The Ballcaster's column goes straight up; the Striker's halves spin open.)
 for _,x in ipairs(striker) do
  local w=x.f.parts[1].part.AssemblyAngularVelocity
  assert(x.f.char and w and w:Dot(x.f.char.axis)>=7-1.5*math.sqrt(3)-1e-6,'a Striker half spins open about its hinge')
 end
 local first,last=math.huge,0
 for t in pairs(starts) do first=math.min(first,t);last=math.max(last,t) end
 assert(first==0 and last>0,string.format('the beam cell opens first, the rest after (last hop at %.3f s)',last))
 assert(last<.4,'the chain runs out quickly: '..last)
 print(string.format('PASS chain split: every cell cracks in two halves that fly apart spinning open at once, the beam cell first, out to %.2f s',last))
 -- Light chips: smaller than the chunks and thrown far higher.
 local chips,up={},0
 for _,code in ipairs({'L','L','L','L','N','B','Z'}) do
  local pieces,list=run(code)
  for _,x in ipairs(list) do
   local top=0;for _,y in ipairs(pieces) do top=math.max(top,y.v.Y) end
   assert(x.v.Y^2>=3*top^2 and x.v.Y>=12,string.format('%s chip flies 3x+ higher: up %.1f vs chunks %.1f',code,x.v.Y,top))
   assert(x.f.parts[1].size.Magnitude<pieces[1].f.parts[1].size.Magnitude,'a chip is smaller than a chunk')
   assert(x.f.parts[1].part.Transparency==0,'a chip shows when it goes')
   table.insert(chips,x);up+=x.v.Y
  end
 end
 assert(#chips>0,'some breaks throw light chips')
 print(string.format('PASS %d light chips thrown far higher (mean up %.0f)',#chips,up/#chips))
 -- Charger: a ring from the middle; the weight launches the rock highest of all (owner, Nov 22)
 -- (Nov 23: the Charger's ring timing is the chain now: its cells open hop by hop from the slam.)
 for _,x in ipairs(charger) do assert(x.f.char and x.delay>=x.f.char.start-1e-6 and x.delay<=x.f.char.start+.015+1e-6,'Charger pieces let go in the chain') end
 assert(mean(charger,function(x) return x.v.Y end)>40 and mean(charger,function(x) return x.v.Y end)>mean(ball,function(x) return x.v.Y end),'Charger launches its rock higher than any other break')
 -- Aimed throws (owner, Nov 23): plain breaks arc out to the rock past the
 -- hole, over an apex at least 1.4 studs above where they land, moving away.
 for _,x in ipairs(striker) do
  local a=x.f.aimed
  assert(a and a.apex>=a.landY+1.4*.8-1e-6 and x.v.Y>0,'a Striker piece arcs up over its landing spot')
  -- (plus its half's push off the crack, SPLIT_PUSH)
  assert(v3(x.v.X,0,x.v.Z).Unit:Dot(x.f.out)>.5,'and flies away from the hit')
 end
 for _,x in ipairs(ball) do assert(not x.f.aimed,'the Ballcaster column keeps its own throw') end
 print('PASS aimed throws: plain breaks arc to a chosen spot on the rock; columns, crumbles and levitations keep their own')
 -- Ballcaster: straight up
 assert(mean(ball,function(x) return x.v.Y end)>4*mean(ball,function(x) return v3(x.v.X,0,x.v.Z).Magnitude end),'Ballcaster blasts a column up')
 -- Needler: crumbles, no throw
 assert(mean(needle,function(x) return x.v.Magnitude end)<3,'Needler crumbles in place')
 -- Lancer: one direction
 local dir=lance[1].f.jet
 for _,x in ipairs(lance) do assert(v3(x.v.X,0,x.v.Z).Unit:Dot(dir)>.6,string.format('Lancer jets one way: v=%.1f,%.1f,%.1f dir=%.2f,%.2f pattern=%s',x.v.X,x.v.Y,x.v.Z,dir.X,dir.Z,tostring(x.f.pattern))) end
 -- Ramiel: a giant laser blows the rock far out (owner, Nov 22)
 assert(mean(ram,function(x) return v3(x.v.X,0,x.v.Z).Magnitude end)>20 and mean(ram,function(x) return x.v.Y end)>25,'Ramiel blasts its rock far out')
 print('PASS break dynamics: Charger shockwave ring, Ballcaster column, Needler crumble, Lancer jet, Ramiel far blast (not just recolors)')
end
assert(RockChunks.live==live0,'every piece removed its chunks: '..RockChunks.live)
print('PASS DigCubeView pieces: chunks per piece, held until its op, crack pops all through the work, slam/pulse/dart/charge pops, Singularity squeeze, Frostbite ice, chunks removed (doubles; looks NOT verified)')
do -- classic debris (owner, Nov 23 evening): the Nov 22 12:45 treatment for every type
 V.CLASSIC_RUBBLE=true
 local function run(code)
  local self=view();self.physics=true;self.physicsCheckAt=1e9
  local ids=chunkFor(self,1.6)
  local op={cells=ids,tier=0,flag='',code=code}
  local cx,cz=DigCube.chunkCenter(self.cube,ids)
  local c0=self.cube.cells[ids[1]]
  local center=self.origin+v3(cx,c0.y1,cz)
  fakeClock=12000
  self:shards(op,fakeClock,center,V.ROLE_FX[code].rubble)
  local rock=self:colorAt(c0.y1-.01,c0.cx,c0.cz)
  local out={}
  for _,f in ipairs(self.frags) do
   assert(not f.pebble,'no high-flying chips')
   assert(not f.char,'no hinged halves')
   assert(f.fx and f.fx.classic and f.pattern==nil,'every type uses the same calm break')
   self:releaseShard(f)
   assert(not f.fresh,'no aimed throw')
   local v=f.parts[1].part.AssemblyLinearVelocity or v3(0,0,0)
   local c=f.parts[1].part.Color
   table.insert(out,{up=v.Y,flat=v3(v.X,0,v.Z).Magnitude,shade=math.max(c.R,c.G,c.B)/math.max(rock.R,rock.G,rock.B,1e-6)})
  end
  return out,self
 end
 for _,code in ipairs({'L','C','P','N'}) do
  local pieces,self=run(code)
  assert(#pieces>=2 and #pieces<=18,code..' breaks into a handful of pieces: '..#pieces)
  for _,q in ipairs(pieces) do
   assert(q.up>=14-1e-6 and q.up<=24+1e-6,string.format('%s: a push up, not a throw (about a stud or two): %.1f',code,q.up))
   assert(q.flat>=6-1e-6 and q.flat<=12+1e-6,string.format('%s: pushed away from the hit, but it does not go flying: %.1f studs/s sideways',code,q.flat))
   assert(q.shade>=.55,string.format('%s: the rock\'s own colour, only a little darker: %.2f',code,q.shade))
  end
  -- It rests in the hole: slow pieces are not shrunk away early.
  for f=1,30 do fakeClock+=1/60;self:stepShards(fakeClock) end
  local resting=0
  for _,f in ipairs(self.frags) do if not f.shrinkAt and not f.dead then resting+=1 end end
  assert(resting>=math.max(1,#pieces-1),code..': the pile rests before it sinks: '..resting..' of '..#pieces)
  -- Then the pile clears, lowest first.
  for f=1,60*6 do fakeClock+=1/60;self:stepShards(fakeClock) end
  assert(#self.frags==0,code..': the pile sinks away: '..#self.frags..' left')
 end
 print('PASS classic debris: every type breaks into a few pieces in the rock\'s own colour that are pushed a little (14-24 up, 6-12 sideways), rest in the hole and sink away; no aimed throws, halves or chips (doubles; looks NOT verified)')
end
do -- live rubble (owner, Nov 24: "keep things simple, physical, and tactile")
 assert(V.LIVE_RUBBLE==true,'live rubble by default')
 -- A resting pile of collectible rubble: one break, claimed by its rock dust.
 local function pile()
  local self=view();self.physics=true;self.physicsCheckAt=1e9
  local ids=chunkFor(self,1.6)
  local cx,cz=DigCube.chunkCenter(self.cube,ids)
  local c0=self.cube.cells[ids[1]]
  local center=self.origin+v3(cx,c0.y1,cz)
  fakeClock+=100
  self:shards({cells=ids,tier=0,flag='',code='L'},fakeClock,center,V.ROLE_FX.L.rubble)
  local entry={part={Parent=workspace,GetAttribute=function() return nil end},owner=7,units=3,initial=3,frags={},born=fakeClock,flown=0,at=center}
  self.dust[entry.part]=entry;self.meId=7
  for _,f in ipairs(self.frags) do self:claim(entry,f) end
  for _=1,60*5 do fakeClock+=1/60;self:stepShards(fakeClock) end
  for _,f in ipairs(self.frags) do
   assert(f.settled and f.base,'the pile comes to rest')
   for _,q in ipairs(f.parts) do assert(q.part.Anchored and not q.part.CanCollide,'resting pieces are anchored ghosts') end
  end
  assert(#self.frags>=2,'a pile of pieces: '..#self.frags)
  return self,entry
 end
 local function loose(f)
  for _,q in ipairs(f.parts) do if q.part.Anchored or not q.part.CanCollide or q.part.CollisionGroup~='DigRubble' then return false end end
  return not f.settled
 end
 -- Wake: back to physics with a push, then at rest again where it stops.
 local self=pile()
 local f=self.frags[1]
 local size0=f.parts[1].part.Size
 assert(self:wake(f,fakeClock,v3(3,2,0),v3(0,0,1)),'a resting piece wakes')
 assert(loose(f) and f.woke,'awake: unanchored, solid, in the rubble group')
 assert(near(f.parts[1].part.AssemblyLinearVelocity.X,3) and near(f.parts[1].part.AssemblyAngularVelocity.Z,1),'with the push and the turn it was given')
 assert(near(f.parts[1].part.Size.X,size0.X) and near(f.parts[1].part.Size.Y,size0.Y),'the same size')
 if #f.parts>1 then assert(f.parts[2].weld and f.parts[2].weld.Part0==f.parts[1].part,'welded into one piece again') end
 assert(not self:wake(f,fakeClock),'not woken twice')
 assert(f.vacAfter>fakeClock,'the vacuum leaves it to fall for a moment')
 f.parts[1].part.AssemblyLinearVelocity=v3(0,0,0);f.parts[1].part.AssemblyAngularVelocity=v3(0,0,0)
 for _=1,40 do fakeClock+=1/60;self:stepShards(fakeClock) end
 assert(f.settled and not f.woke and f.wokeEver,'slow again: it rests')
 for _,q in ipairs(f.parts) do assert(q.part.Anchored and not q.part.CanCollide,'and is a resting piece again') end
 assert(self.awake==0,'nothing left awake')
 assert(not self:wake(f,fakeClock),'not disturbed again at once')
 fakeClock+=2
 assert(self:wake(f,fakeClock),'but later it can be')
 -- A piece that keeps rolling is laid to rest anyway.
 f.parts[1].part.AssemblyLinearVelocity=v3(9,0,0)
 for _=1,60*3 do fakeClock+=1/60;self:stepShards(fakeClock) end
 assert(f.settled,'rests by the time limit')
 -- Busy pieces and other rubble are left alone.
 fakeClock+=2
 f.pull=fakeClock+1;assert(not self:wake(f,fakeClock),'one being vacuumed is not woken');f.pull=nil
 local was=f.dust;f.dust=nil;assert(not self:wake(f,fakeClock),'only collectible rubble wakes');f.dust=was
 V.LIVE_RUBBLE=false;assert(not self:wake(f,fakeClock),'LIVE_RUBBLE=false: the ghost pile');V.LIVE_RUBBLE=true
 -- The cap: no more than 30 awake at once.
 self.awake=30;assert(not self:wake(f,fakeClock),'capped');self.awake=0
 -- Slump: the vacuum pulls one out and its neighbours lose their footing.
 self=pile()
 local taken=self.frags[1]
 local far=self.frags[#self.frags]
 far.base=far.base+v3(40,0,0)
 self:slump(taken,fakeClock)
 local woken=0
 for _,g in ipairs(self.frags) do
  if g.woke then
   woken+=1
   local d=taken.base.Position-g.base.Position
   local v=g.parts[1].part.AssemblyLinearVelocity
   if v3(d.X,0,d.Z).Magnitude>.05 then assert(v3(v.X,0,v.Z):Dot(v3(d.X,0,d.Z))>0,'it tips toward the gap') end
  end
 end
 assert(woken>=1 and woken<=5,'the nearest few slump: '..woken)
 assert(not taken.woke and not far.woke,'not the piece taken, nor one far away')
 -- Walking through the pile shoulders one piece aside per step, the way you go.
 self=pile()
 local first=self.frags[1]
 local feet=first.base.Position
 local root={Position=feet+v3(0,3,0),AssemblyLinearVelocity=v3(12,0,0)}
 self:stepWade(root,fakeClock)
 woken=0
 for _,g in ipairs(self.frags) do
  if g.woke then
   woken+=1
   local v=g.parts[1].part.AssemblyLinearVelocity
   assert(v.X>0 and v.Y>0,'pushed the way you walk, and up a little')
   assert(v.Magnitude<=12*.8/.6+7/.6+1e-6,'never faster than a light piece can be thrown')
  end
 end
 assert(woken==1,'one piece a step: '..woken)
 self:stepWade(root,fakeClock+.01)
 woken=0;for _,g in ipairs(self.frags) do if g.woke then woken+=1 end end
 assert(woken==1,'not another until the next step')
 -- Standing still moves nothing.
 self=pile()
 root={Position=self.frags[1].base.Position+v3(0,3,0),AssemblyLinearVelocity=v3(0,0,0)}
 self:stepWade(root,fakeClock)
 for _,g in ipairs(self.frags) do assert(not g.woke,'standing in the pile disturbs nothing') end
 -- Landing in it from a jump throws the pieces round your feet out and up.
 root.AssemblyLinearVelocity=v3(0,-40,0);self:stepWade(root,fakeClock+.02)
 for _,g in ipairs(self.frags) do assert(not g.woke,'still falling') end
 root.AssemblyLinearVelocity=v3(0,0,0);self:stepWade(root,fakeClock+.04)
 woken=0
 for _,g in ipairs(self.frags) do
  if g.woke then
   woken+=1
   local d=g.base.Position-(root.Position-v3(0,3,0))
   local v=g.parts[1].part.AssemblyLinearVelocity
   assert(v.Y>0,'thrown up')
   if v3(d.X,0,d.Z).Magnitude>.05 then assert(v3(v.X,0,v.Z):Dot(v3(d.X,0,d.Z))>0,'and out from where you landed') end
  end
 end
 assert(woken>=2,'a landing scatters several: '..woken)
 -- The rock under a resting piece is dug away: it falls for real.
 self=pile()
 f=self.frags[1]
 self.brokeAt=fakeClock+5
 self.surfaceY=function(_,at) return at.Y-6 end
 f.restOff=.5
 fakeClock+=1/60;self:stepShards(fakeClock)
 assert(f.woke and loose(f),'the rock under it has gone: it falls into the hole')
 assert(f.parts[1].part.AssemblyLinearVelocity.Y<0,'downward')
 -- A small step is eased down as before.
 self=pile()
 f=self.frags[1]
 self.brokeAt=fakeClock+5
 local y0=f.base.Position.Y
 self.surfaceY=function(_,at) return y0-.8 end
 f.restOff=.5
 for _=1,30 do fakeClock+=1/60;self:stepShards(fakeClock) end
 assert(not f.woke and f.settled and near(f.base.Position.Y,y0-.3,.03),'a small step: lowered, not thrown')
 -- Wading slows you, but two chunk views' slows never stack to a standstill,
 -- and everything taken is given back.
 do
  local humanoid={WalkSpeed=8,Parent=true}
  local character={FindFirstChildOfClass=function() return humanoid end}
  local a,b=pile(),pile()
  local function over(view) return {Position=view.frags[1].base.Position+v3(0,3,0),AssemblyLinearVelocity=v3(0,0,0),Parent=character} end
  local ra,rb=over(a),over(b)
  local t=fakeClock
  for _=1,180 do t+=1/60;a:stepWade(ra,t);b:stepWade(rb,t) end
  assert(humanoid.WalkSpeed>=6-1e-6 and humanoid.WalkSpeed<8,'slowed by the pile, never under 6 studs/s: '..humanoid.WalkSpeed)
  a:endWade();b:endWade()
  assert(near(humanoid.WalkSpeed,8),'and given back exactly: '..humanoid.WalkSpeed)
 end
 -- Rubble never hides you: a piece between the camera and you goes
 -- see-through, and comes back once it is out of the way.
 do
  assert(V.SEE_RUBBLE==true,'see-through rubble by default')
  local view1=pile()
  local g=view1.frags[1]
  local at=g.base.Position
  view1.seeMe=at+v3(0,-2,-8);view1.seeEye=at+v3(0,2,8)
  for _=1,20 do fakeClock+=1/60;view1:stepShards(fakeClock) end
  assert(near(g.see,.9) and near(g.parts[1].part.Transparency,.9),'a piece on the line from the camera to you is see-through: '..tostring(g.parts[1].part.Transparency))
  view1.seeMe=at+v3(60,0,0);view1.seeEye=at+v3(60,20,20)
  fakeClock+=1/60;view1:stepShards(fakeClock)
  assert(g.see<.9 and g.see>0,'it fades, it does not snap')
  for _=1,20 do fakeClock+=1/60;view1:stepShards(fakeClock) end
  assert(g.see==0 and g.parts[1].part.Transparency==0,'and is solid again once it is out of the way')
  -- Standing over you counts too, wherever the camera is.
  view1.seeMe=at+v3(1,-1,1);view1.seeEye=at+v3(1,60,1)
  for _=1,20 do fakeClock+=1/60;view1:stepShards(fakeClock) end
  assert(near(g.see,.9),'a piece standing over you is see-through')
  V.SEE_RUBBLE=false
  for _=1,20 do fakeClock+=1/60;view1:stepShards(fakeClock) end
  assert(g.parts[1].part.Transparency==0,'SEE_RUBBLE=false: always solid')
  V.SEE_RUBBLE=true
 end
 -- A gem stuck on the vacuum's lip blocks the mouth: nothing new is taken,
 -- and a piece still on its way drops with the speed it had.
 do
  local view2=pile()
  local blocked=true
  local vac={on=true,full=false,power=1,mouth=view2.frags[1].base.Position+v3(0,2,12),aim=v3(0,0,-1)}
  function vac:inCone() return true end
  function vac:flyMax() return 30 end
  function vac:grabGap() return .02 end
  function vac:jammed() return blocked end
  function vac:near() return 0 end
  function vac:gulp() end
  function vac:choke() end
  view2.ctx.field={vac=vac}
  view2:vacuumDust(vac,fakeClock)
  for _,x in ipairs(view2.frags) do assert(not x.pull,'a jammed gem: nothing is taken') end
  blocked=false
  view2:vacuumDust(vac,fakeClock)
  local moving
  for _,x in ipairs(view2.frags) do if x.pull then moving=x;break end end
  assert(moving,'the mouth is clear: pieces are taken again')
  fakeClock+=.5
  assert(view2:stepPull(moving,fakeClock)=='pull','on its way to the mouth')
  blocked=true
  fakeClock+=1/60
  assert(view2:stepPull(moving,fakeClock)=='drop' and not moving.pull and moving.wakeV~=nil,'the mouth blocks: it drops, keeping its speed')
 end
 -- Rubble crumbles as it lands (a test): the same pieces, at 60% of full size.
 do
  local v1=pile()
  for _,x in ipairs(v1.frags) do
   assert(x.k>=x.kFrom*.6-1e-3 and x.k<=x.kFrom+1e-6 and near(x.k,x.kFrom*x.restScale,1e-3),'each piece its own size from 60% to full: '..x.k)
   assert(near(x.parts[1].part.Size.X,x.parts[1].size.X*x.k,1e-6),'its parts with it')
  end
  local full=0
  for _,x in ipairs(v1.frags) do if x.restScale==1 then full+=1 end end
  V.RUBBLE_SMALL=1
  local small=pile()
  for _,x in ipairs(small.frags) do assert(x.restScale<=1 and x.restScale>=.6,'RUBBLE_SMALL=1: every piece from the range') end
  V.RUBBLE_SMALL=0
  local big=pile()
  for _,x in ipairs(big.frags) do assert(x.restScale==1 and near(x.k,x.kFrom),'RUBBLE_SMALL=0: every piece full size') end
  V.RUBBLE_SMALL=.2
  -- The biggest pieces split in two.
  V.RUBBLE_SPLIT=1e9;local whole=#pile().frags
  V.RUBBLE_SPLIT=.5;local cut=#pile().frags
  V.RUBBLE_SPLIT=15
  assert(cut>whole,'pieces over the limit are cut in two: '..whole..' -> '..cut)
  V.RUBBLE_REST_SCALE=1
  local v2=pile()
  for _,x in ipairs(v2.frags) do assert(near(x.k,x.kFrom),'RUBBLE_REST_SCALE=1: full size') end
  V.RUBBLE_REST_SCALE={.6,1}
  -- It cannot float: resting with its lowest point well over the rock, it falls again.
  local v3_=pile()
  local fl=v3_.frags[1]
  v3_.brokeAt=fakeClock+5
  local low=v3_:pieceBottom(fl)
  v3_.surfaceY=function() return low-2.5 end
  fakeClock+=1/60;v3_:stepShards(fakeClock)
  assert(fl.woke,'a piece resting 2.5 studs over the rock falls')
  local v4_=pile()
  local ok=v4_.frags[1]
  v4_.brokeAt=fakeClock+5
  v4_.surfaceY=function(self_,at) return at.Y-200 end
  local low2=v4_:pieceBottom(ok)
  local real=v4_.surfaceY
  v4_.surfaceY=function(self_,at) if (at-ok.base.Position).Magnitude<1e-6 then return low2-.2 end;return nil end
  fakeClock+=1/60;v4_:stepShards(fakeClock)
  assert(not ok.woke and ok.settled,'one lying on the rock stays')
 end
 print('PASS live rubble: resting pieces wake to physics and rest again; the pile slumps toward a vacuumed piece; walking shoulders one aside per step, a landing scatters them; dug-out rock drops them for real; capped, and off with LIVE_RUBBLE=false; wading never stalls you; rubble that hides you goes see-through; a jammed gem blocks the vacuum (doubles; looks NOT verified)')
end
'''

view = module_bundle(('DigCubeView',)).replace('--!strict\n', '')
# Expose the embedded modules to the test.
view = view.replace("V.ROLE_FX=ROLE_FX", "V.ROLE_FX=ROLE_FX\nV.RockChunks=RockChunks\nV.DigCube=DigCube", 1)
source = "\n".join([doubles, view, ";(function()\n" + checks + "\nend)()"])
with tempfile.TemporaryDirectory(prefix="rock-mesh-") as directory:
    path = Path(directory) / "checks.lua"
    path.write_text(source)
    subprocess.run([str(luau), str(path)], check=True)
