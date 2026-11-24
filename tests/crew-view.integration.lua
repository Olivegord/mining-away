-- CrewView against the API doubles: buttons appear only on a field, charge
-- fills them, full buttons fire by tap or key, Overdrive glows on the boosted
-- drones and a Shockwave sweeps in, bursts and cleans up. Not engine QA.
local UDim={new=function(a,b) return {Scale=a,Offset=b} end}
local NumberSequenceKeypoint=NumberSequenceKeypoint or {new=function(t,v) return {Time=t,Value=v} end}
local NumberRange=NumberRange or {new=function(a,b) return {Min=a,Max=b or a} end}
do local nativeType=typeof; typeof=function(x) return getmetatable(x)==VM and (x.R~=nil and 'Color3' or 'Vector3') or nativeType(x) end end
local uis={InputBegan=signal(),TouchEnabled=false,KeyboardEnabled=true}
local stockService=game.GetService
function game:GetService(n)
 if n=='UserInputService' then return uis end
 if n=='GuiService' then return {GetGuiInset=function() return Vector2.new(0,0) end} end
 return stockService(self,n)
end
local stockNew=Instance.new
Instance.new=function(class)
 local i=stockNew(class)
 if class=='TextButton' then i.Activated=signal() end
 if class=='Humanoid' then i.CameraOffset=Vector3.zero end
 return i
end
Color3.fromRGB=Color3.fromRGB or function(r,g,b) return Color3.new(r/255,g/255,b/255) end
-- (CFrame pieces the flag's landing uses that the doubles lack.)
CFrame.fromAxisAngle=CFrame.fromAxisAngle or function() return CFrame.new(0,0,0) end
do local mt=getmetatable(CFrame.new(0,0,0));mt.__add=mt.__add or function(c,v) local n=CFrame.new(c.Position+v);n.yaw=c.yaw;return n end end
-- (And what the javelin's pose uses: X/Y/Z, VectorToWorldSpace, a
-- three-argument fromMatrix. The double only tracks yaw.)
do
 local mt=getmetatable(CFrame.new(0,0,0))
 local index=mt.__index
 mt.__index=function(c,k)
  if k=='X' or k=='Y' or k=='Z' then return c.Position[k] end
  if k=='VectorToWorldSpace' then return function(self,v) return self:PointToWorldSpace(v)-self.Position end end
  return index(c,k)
 end
 local fromMatrix=CFrame.fromMatrix
 CFrame.fromMatrix=function(p,r,u,b) return fromMatrix(p,r,u,b or Vector3.new(0,0,1)) end
end
-- @module
local net=Instance.new('Folder');net.Name='MiningAway';net.Parent=game:GetService('ReplicatedStorage')
local fx=Instance.new('RemoteEvent');fx.Name='CrewFX';fx.Parent=net
local world=Instance.new('Folder');world.Name='MiningAway';world.Parent=workspace
local map=Instance.new('Folder');map.Name='Map';map.Parent=world
local run=Instance.new('Folder');run.Name='CrystalRun';run.Parent=map
local zone=Instance.new('Folder');zone.Name='Quartz';zone.Parent=run
local bed=fixturePart(zone,'Field',Vector3.new(0,4,-82),Vector3.new(32,1,32));bed:SetAttribute('WholeField',true)
local droneFolder=Instance.new('Folder');droneFolder.Name='Drones';droneFolder.Parent=world
local source=Instance.new('Model');source:SetAttribute('DroneId','7:drone:1');source.Parent=droneFolder
local localFX=Instance.new('Folder')
local viewModel=Instance.new('Model');viewModel.Name='View_7:drone:1';viewModel.Parent=localFX
local hull=Instance.new('Part');hull.Name='Hull';hull.Parent=viewModel;viewModel.PrimaryPart=hull
local pl=player(7)
local gui=Instance.new('Frame')
local sent={}
local beats,sounds=0,{}
local crew=CrewView.new({gui=gui,player=pl,world=world,localFX=localFX,
 command={FireServer=function(_,action,payload) table.insert(sent,{action=action,payload=payload}) end},
 audio={play=function(_,name) table.insert(sounds,name) end},
 presentation={cameraBeat=function() beats+=1 end},
 reduced=function() return false end,hidden=function() return false end,
 profile=function() return {run={id='run-1'}} end})
local http=game:GetService('HttpService')
local function setCrew(charge,activeUntil)
 pl:SetAttribute('MA_Crew',http:JSONEncode({{role='Striker',kind='Barrage',name='Laser Barrage',color={90,230,255},charge=charge,need=6}}))
end
-- Off the field: no buttons.
pl.Character:PivotTo(CFrame.new(Vector3.new(0,4,0)))
setCrew(2)
crew:update(realTime)
assert(crew.dock.Visible==false,'buttons must hide off the field')
-- On the field: one button, partly filled, not ready.
pl.Character:PivotTo(CFrame.new(Vector3.new(0,7,-82)))
crew:update(realTime)
assert(crew.dock.Visible and crew.buttons[1] and crew.buttons[1].holder.Visible,'one button on the field')
assert(crew.buttons[1].name.Text=='Laser Barrage')
crew:fire(1)
assert(#sent==0,'a partly charged button must not fire')
-- Charged: tap and key both fire.
setCrew(6)
for _=1,30 do realTime+=1/60;crew:update(realTime) end
assert(crew.buttons[1].readyAt,'full button should be ready')
crew.buttons[1].ring.Activated:Fire()
assert(#sent==1 and sent[1].action=='CrewAbility' and sent[1].payload.role=='Striker' and sent[1].payload.runId=='run-1')
uis.InputBegan:Fire({KeyCode=Enum.KeyCode.Q},false)
assert(#sent==2,'Q fires the first button')
uis.InputBegan:Fire({KeyCode=Enum.KeyCode.Q},true)
assert(#sent==2,'typing in a text box must not fire')
-- Barrage: the drone charges an orb, then fires one beam at its rock.
local bursts=0
RoleVisuals.ImpactParticles=function() bursts+=1 end
fx.OnClientEvent:Fire({kind='Barrage',name='Laser Barrage',owner=7,color=Color3.new(0,1,1),
 shots={{drone='7:drone:1',position=Vector3.new(0,5,-82),at=realTime+.5}}})
assert(#crew.banners==1,'the player who fired sees a banner')
realTime+=.2;crew:update(realTime)
assert(localFX:FindFirstChild('CrewCharge') and localFX:FindFirstChild('CrewAim'),'drone should charge before firing')
realTime+=.4;crew:update(realTime)
assert(localFX:FindFirstChild('CrewBeam') and not localFX:FindFirstChild('CrewCharge') and bursts==1 and beats==1,'beam fires once with a burst and camera beat')
realTime+=.5;crew:update(realTime)
assert(not localFX:FindFirstChild('CrewBeam') and #crew.beams==0,'beam must clean up')
realTime+=2;crew:update(realTime)
-- Shockwave: ring sweeps in, bursts once with a camera beat, then cleans up.
 bursts=0
fx.OnClientEvent:Fire({kind='Shockwave',name='Mega Ball',owner=7,position=Vector3.new(0,5,-82),color=Color3.new(1,0,1),radius=12,impact=.42})
assert(localFX:FindFirstChild('CrewShockwave'),'shockwave ring missing')
assert(#crew.banners==1,'the player who fired sees a banner')
realTime+=.5;crew:update(realTime)
assert(bursts==1 and beats==2,'shockwave should burst once with a camera beat')
realTime+=1;crew:update(realTime)
assert(not localFX:FindFirstChild('CrewShockwave') and #crew.shocks==0,'shockwave must clean up')
realTime+=2;crew:update(realTime)
assert(#crew.banners==0,'banner must clear')
-- Someone else's shockwave: visible, but no banner for this player.
fx.OnClientEvent:Fire({kind='Shockwave',name='Mega Ball',owner=99,position=Vector3.new(0,5,-82),color=Color3.new(1,0,1),radius=12,impact=.42})
assert(#crew.banners==0 and #crew.shocks==1)
-- The dig toolbar (owner, Nov 24): on the dig field, two slots. A press
-- takes a tool out and the same press puts it away (no holding). The plot
-- marker is thrown: it flies an arc and the plot is asked for where it lands.
do
 local plot=crew.plot
 assert(crew.bar and crew.bar.Visible==false,'no toolbar off the dig field')
 local before=#sent
 uis.InputBegan:Fire({KeyCode=Enum.KeyCode.Two},false)
 assert(crew.tool==nil,'2 does nothing off the dig field')
 pl.Character:PivotTo(CFrame.new(Vector3.new(161,6.8,3)))
 pl:SetAttribute('MA_Digging',true);pl:SetAttribute('MA_DigPlotSize',40);pl:SetAttribute('MA_DigGround',3.8)
 realTime+=1;crew:update(realTime)
 assert(crew.bar.Visible,'the toolbar shows on the dig field')
 for _,strip in ipairs(plot.ghost) do assert(strip.Transparency==1,'no preview square until the marker is out') end
 -- The vacuum: one press and it runs; press again and it stops.
 pl.Character:FindFirstChildOfClass('Humanoid').WalkSpeed=16
 uis.InputBegan:Fire({KeyCode=Enum.KeyCode.V},false)
 assert(crew.tool=='vacuum' and crew:vacuumHeld(),'V takes the vacuum out and it runs')
 local hum=pl.Character:FindFirstChildOfClass('Humanoid')
 local walk=hum and hum.WalkSpeed
 realTime+=.5;crew:update(realTime)
 if hum then assert(hum.WalkSpeed==walk-6,'holding the vacuum slows you: '..tostring(hum.WalkSpeed)) end
 assert(crew:vacuumHeld(),'it keeps running with nothing held down')
 crew.slots.vacuum.ring.Activated:Fire()
 assert(crew.tool==nil and not crew:vacuumHeld(),'pressing the slot again puts it away')
 crew:update(realTime)
 if hum then assert(hum.WalkSpeed==walk,'putting it away gives the speed back exactly') end
 realTime+=.5
 uis.InputBegan:Fire({KeyCode=Enum.KeyCode.One},false)
 assert(crew.tool=='vacuum','1 is the vacuum slot')
 realTime+=.5
 uis.InputBegan:Fire({KeyCode=Enum.KeyCode.Two},false)
 assert(crew.tool=='plot' and not crew:vacuumHeld(),'2 swaps to the plot marker')
 -- Throw like a javelin (owner, Nov 24): hold to draw back (the arc
 -- lengthens), let go to throw along the camera's heading.
 local hr=pl.Character.HumanoidRootPart
 local short=crew:throwTarget(hr,0,3.8)
 local long=crew:throwTarget(hr,1,3.8)
 local flatD=function(v) return Vector3.new(v.X-hr.Position.X,0,v.Z-hr.Position.Z).Magnitude end
 assert(math.abs(flatD(short)-8)<1e-3 and math.abs(flatD(long)-46)<1e-3,'no charge throws 8 studs, a full charge 46: '..flatD(short)..' '..flatD(long))
 assert(crew:press(),'pressing with the flag out starts the draw-back')
 assert(#plot.throws==0 and #sent==before,'nothing thrown while held')
 realTime+=.55
 local half=crew:power()
 assert(half and half>.4 and half<.6,'the charge fills over about a second: '..tostring(half))
 assert(crew:release(),'letting go throws')
 assert(crew.throwAnim and #plot.throws==0 and #sent==before,'the arm whips forward; it is still in your hand')
 assert(not crew:release(),'a second release does nothing')
 assert(crew:click(),'a tap during the throw is still the throw\'s')
 realTime+=.1;crew:update(realTime)
 assert(crew.tool==nil and #plot.throws==1 and #sent==before,'it leaves your hand at the top of the whip; nothing is asked yet')
 local target=plot.throws[1].to
 assert(flatD(target)>8 and flatD(target)<46,'a half charge lands between the ends')
 local flight=plot.throws[1].T
 realTime+=.1;crew:update(realTime)
 assert(#sent==before and plot.throws[1].state=='fly','still flying')
 realTime+=flight;crew:update(realTime)
 assert(plot.throws[1].state=='stuck' and #sent==before,'stuck in, settling: the plot is not asked for yet')
 realTime+=.5;crew:update(realTime)
 local last=sent[#sent]
 assert(#sent==before+1 and last.action=='DigPlot' and (last.payload.point-target).Magnitude<1e-3,'after the settle beat the plot is asked for where it landed')
 -- The server's plot: a solid edge.
 pl:SetAttribute('MA_DigPlot','162,-17,202,23,1')
 realTime+=.05;crew:update(realTime)
 assert(plot.reveal and #plot.reveal.walls==4 and #plot.reveal.posts==4,'the square appears with walls of light on its edges and posts at its corners')
 assert(plot.throws[1].state=='planted','the javelin that asked for it stays planted')
 realTime+=1.4;crew:update(realTime)
 for _,strip in ipairs(plot.mark) do assert(strip.Transparency<.5,'the marked plot has a solid edge') end
 assert(plot.reveal==nil,'the walls and posts fade and clean up')
 realTime+=6;crew:update(realTime)
 assert(#plot.throws==1 and plot.throws[1].state=='planted','it stays planted while the plot is dug')
 pl:SetAttribute('MA_DigPlot',nil)
 realTime+=.05;crew:update(realTime)
 assert(plot.throws[1].state=='pull','the plot done: it pulls out')
 realTime+=.6;crew:update(realTime)
 assert(#plot.throws==0,'and cleans up')
 -- A throw the server refuses topples over and goes.
 uis.InputBegan:Fire({KeyCode=Enum.KeyCode.Two},false)
 assert(crew.tool=='plot' and crew:press(),'out again, drawing back')
 realTime+=.3;crew:update(realTime)
 assert(crew:release());realTime+=.1;crew:update(realTime)
 realTime+=plot.throws[1].T+.05;crew:update(realTime)
 realTime+=.5;crew:update(realTime)
 assert(plot.throws[1].state=='wait','asked for')
 realTime+=3.1;crew:update(realTime)
 assert(plot.throws[1].state=='fall','no plot came: it topples')
 realTime+=1.2;crew:update(realTime)
 assert(#plot.throws==0,'and cleans up')
 -- A short hide (a menu, the field edge) keeps the tool in hand; a long one puts it away.
 uis.InputBegan:Fire({KeyCode=Enum.KeyCode.V},false)
 assert(crew:vacuumHeld(),'vacuum out')
 pl:SetAttribute('MA_Digging',false)
 realTime+=1;crew:update(realTime)
 assert(crew.tool=='vacuum' and not crew:vacuumHeld(),'off the field a moment: paused, still in hand')
 pl:SetAttribute('MA_Digging',true)
 realTime+=.1;crew:update(realTime)
 assert(crew:vacuumHeld(),'back on: it runs again')
 pl:SetAttribute('MA_Digging',false)
 realTime+=1;crew:update(realTime);realTime+=2.6;crew:update(realTime)
 assert(not crew.bar.Visible and crew.tool==nil,'leaving the dig hides the toolbar and empties your hand')
 for _,strip in ipairs(plot.mark) do assert(strip.Transparency==1,'a finished plot loses its edge') end
end
print('PASS CrewView buttons, charge, tap/key firing, Barrage charge/beam, Shockwave cleanup, and the dig toolbar (press-to-equip vacuum, javelin: charge, whip, throw, stick, reveal, planted until the plot is done, refused throws topple; a short hide keeps the tool) (API doubles; not engine QA)')
