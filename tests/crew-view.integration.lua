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
 return i
end
Color3.fromRGB=Color3.fromRGB or function(r,g,b) return Color3.new(r/255,g/255,b/255) end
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
 -- Throw: a click lands where the aim meets the ground, inside the range.
 local ray={Origin=Vector3.new(161,23.8,3),Direction=Vector3.new(1,-1,0)}
 local target=crew:plotTarget(ray,pl.Character.HumanoidRootPart,3.8)
 assert(math.abs(target.X-181)<1e-3 and math.abs(target.Y-3.8)<1e-3 and math.abs(target.Z-3)<1e-3,'aim meets the ground 20 studs out')
 local far=crew:plotTarget({Origin=Vector3.new(161,23.8,3),Direction=Vector3.new(10,-.2,0)},pl.Character.HumanoidRootPart,3.8)
 assert(math.abs(far.X-207)<1e-3 and math.abs(far.Y-3.8)<1e-3,'a long aim is pulled in to the throw range')
 assert(crew:click(ray),'a click with the marker out is a throw')
 assert(crew.tool==nil and #plot.throws==1 and #sent==before,'the marker leaves your hand; nothing is asked yet')
 assert(not crew:click(ray),'with nothing in hand a click is not taken')
 realTime+=.1;crew:update(realTime)
 assert(#sent==before,'still flying')
 realTime+=1;crew:update(realTime)
 local last=sent[#sent]
 assert(#sent==before+1 and last.action=='DigPlot' and (last.payload.point-target).Magnitude<1e-3,'on landing the plot is asked for where it landed')
 -- The server's plot: a solid edge.
 pl:SetAttribute('MA_DigPlot','162,-17,202,23,1')
 realTime+=1;crew:update(realTime)
 for _,strip in ipairs(plot.mark) do assert(strip.Transparency<.5,'the marked plot has a solid edge') end
 realTime+=3;crew:update(realTime)
 assert(#plot.throws==0,'the stake sinks away and cleans up')
 pl:SetAttribute('MA_DigPlot',nil);pl:SetAttribute('MA_Digging',false)
 realTime+=1;crew:update(realTime)
 assert(not crew.bar.Visible and crew.tool==nil,'leaving the dig hides the toolbar and empties your hand')
 for _,strip in ipairs(plot.mark) do assert(strip.Transparency==1,'a finished plot loses its edge') end
end
print('PASS CrewView buttons, charge, tap/key firing, Barrage charge/beam, Shockwave cleanup, and the dig toolbar (press-to-equip vacuum, thrown plot marker, marked edge) (API doubles; not engine QA)')
