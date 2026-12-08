-- A drone's one world-space status (owner, Nov 29: "drone uis are coming
-- back! get back the old thinking ui and the bars, now with gradients of
-- course"). One thing at a time over the drone, by priority:
--  * "!" (AlertFrom..AlertUntil, server): it understood. Marking a plot, or
--    after it has thought about you walking off. The server holds the drone
--    still while it shows ("any time they have exclamation mark the drone
--    should not be accelerating").
--  * The thinking spinner (State Thinking, ThinkUntil): the old ring of eight
--    squares running round, each lit with a gradient.
--  * The battery: only when it is low (one red bar, blinking: "they should
--    also only have a low battery symbol"), and while it naps, filling up
--    bar by bar; full, it flashes white and fades away ("when they go to
--    sleep, they dont have a unique icon, it just shows the battery thing
--    filling up, when its full, it flashes white then, it fades away").
-- Used by the crew (Client renderDrone) and the helpers (HelperView), which
-- publish Battery with MaxBattery 1.
local Status={}
local INK=Color3.fromRGB(34,24,44)
local WHITE=Color3.new(1,1,1)
local GO_TOP,GO_BOTTOM=Color3.fromRGB(150,255,170),Color3.fromRGB(40,200,104)
local LOW_TOP,LOW_BOTTOM=Color3.fromRGB(255,150,140),Color3.fromRGB(232,46,70)
local GOLD_TOP,GOLD_BOTTOM=Color3.fromRGB(255,236,120),Color3.fromRGB(255,150,30)
local TICK_TOP,TICK_BOTTOM=Color3.fromRGB(255,255,255),Color3.fromRGB(170,214,255)
local HEAVY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.ExtraBold)
local BARS=4
local LOW=.3
-- (Nov 29 later: "it should show the battery draining, but only appear when
-- the battery is low, instead of just appearing": it grows and fades in,
-- the charge eases down smoothly, gold turning red as it empties; no blink.)
local APPEAR=.35
-- The white flash and the fade after a full charge (seconds).
local FLASH,FADE=.22,.7
local NAPPING={Drowsy=true,Sleep=true}

local function frame(parent,name,w,h,color)
 local f=Instance.new('Frame');f.Name=name;f.Size=UDim2.fromOffset(w,h);f.BorderSizePixel=0
 f.BackgroundColor3=color or WHITE;f.Parent=parent
 return f
end
local function gradient(o,top,bottom)
 local g=Instance.new('UIGradient');g.Rotation=90
 g.Color=ColorSequence.new(top,bottom);g.Parent=o
 return g
end
local function outline(o,thick)
 local s=Instance.new('UIStroke');s.Color=INK;s.Thickness=math.max(1.25,(thick or 2)*.7);s.LineJoinMode=Enum.LineJoinMode.Round
 s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;s.Parent=o
 return s
end
local function centered(o)
 o.AnchorPoint=Vector2.new(.5,.5);o.Position=UDim2.fromScale(.5,.5)
end

local function new(adornee)
 local gui=Instance.new('BillboardGui')
 gui.Name='DroneWorkStatus';gui.Adornee=adornee
 gui.Size=UDim2.fromOffset(64,48);gui.MaxDistance=90;gui.LightInfluence=0
 gui.AlwaysOnTop=false;gui.ResetOnSpawn=false;gui.Parent=adornee

 -- The thinking ring: eight squares round a 3x3, the lit one running round.
 local spinner=frame(gui,'Spinner',22,22);spinner.BackgroundTransparency=1;centered(spinner)
 local ticks={}
 local positions={{1,0},{2,0},{2,1},{2,2},{1,2},{0,2},{0,1},{0,0}}
 for i,at in ipairs(positions) do
  local tick=frame(spinner,'Step'..i,6,6);tick.Position=UDim2.fromOffset(1+at[1]*7,1+at[2]*7)
  gradient(tick,TICK_TOP,TICK_BOTTOM);outline(tick,1.5)
  ticks[i]=tick
 end

 -- "!": a heavy gold mark, outlined in ink, that pops in.
 local alert=Instance.new('TextLabel');alert.Name='Alert';alert.BackgroundTransparency=1
 alert.Size=UDim2.fromOffset(30,44);centered(alert);alert.Text='!';alert.TextSize=40;alert.FontFace=HEAVY
 alert.TextColor3=WHITE;alert.Parent=gui
 gradient(alert,GOLD_TOP,GOLD_BOTTOM)
 local alertInk=Instance.new('UIStroke');alertInk.Color=INK;alertInk.Thickness=3;alertInk.LineJoinMode=Enum.LineJoinMode.Round;alertInk.Parent=alert
 local alertScale=Instance.new('UIScale');alertScale.Parent=alert

 -- The battery: an ink case with a nub, BARS bars inside.
 local battery=frame(gui,'Battery',34,18,INK);centered(battery);battery.BackgroundTransparency=.25
 outline(battery,2)
 local nub=frame(battery,'Nub',3,8,INK);nub.AnchorPoint=Vector2.new(0,.5);nub.Position=UDim2.new(1,2,.5,0)
 local bars={}
 local w=math.floor((34-4-(BARS-1)*2)/BARS)
 for i=1,BARS do
  local bar=frame(battery,'Bar'..i,w,12);bar.Position=UDim2.fromOffset(2+(i-1)*(w+2),3)
  local g=gradient(bar,GO_TOP,GO_BOTTOM)
  bars[i]={frame=bar,gradient=g,width=w}
 end
 local batteryScale=Instance.new('UIScale');batteryScale.Parent=battery
 return {gui=gui,spinner=spinner,ticks=ticks,alert=alert,alertInk=alertInk,alertScale=alertScale,
  battery=battery,nub=nub,bars=bars,batteryScale=batteryScale}
end

local function hide(drone)
 local rig=drone.workStatus
 if rig and rig.gui.Enabled then rig.gui.Enabled=false end
end

-- The battery's look: `level` 0..1 across the bars, the bars' colours, the
-- whole case's transparency (fade) and its white (flash).
local function paintBattery(rig,level,top,bottom,fade,white)
 local seq=ColorSequence.new(top:Lerp(WHITE,white),bottom:Lerp(WHITE,white))
 for i,bar in ipairs(rig.bars) do
  local share=math.clamp(level*BARS-(i-1),0,1)
  local px=math.max(0,math.round(bar.width*share))
  bar.frame.Visible=px>0
  bar.frame.Size=UDim2.fromOffset(px,12)
  bar.frame.BackgroundTransparency=fade
  if bar.gradient.Color~=seq then bar.gradient.Color=seq end
 end
 rig.battery.BackgroundTransparency=.25+.75*fade
 rig.nub.BackgroundTransparency=fade
 local ink=rig.battery:FindFirstChildOfClass('UIStroke')
 if ink then ink.Transparency=fade end
end

function Status.draw(drone,source,state,role,alive,now,reducedMotion,reducedFlashing)
 local camera=workspace.CurrentCamera
 local adornee=drone.view and drone.view.PrimaryPart
 if not alive or not camera or not adornee or (camera.CFrame.Position-drone.pos).Magnitude>90 then
  hide(drone);return
 end
 local cap=tonumber(source:GetAttribute('MaxBattery')) or 0
 local level=cap>0 and math.clamp((tonumber(source:GetAttribute('Battery')) or cap)/cap,0,1) or 1
 local rig=drone.workStatus
 local clock=os.clock()
 -- The charge as drawn: eased, so a drain reads as a drain.
 drone.statusLevel=drone.statusLevel and drone.statusLevel+(level-drone.statusLevel)*math.min(1,(clock-(drone.statusAt or clock))*3) or level
 drone.statusAt=clock

 -- Nap memory: asleep it shows the charge; the moment it is full (or wakes)
 -- the flash starts, then the fade.
 local napping=cap>0 and state=='Sleep'
 local mem=drone.statusNap or {}
 drone.statusNap=mem
 if napping and level<.999 then mem.asleep=true;mem.flashAt=nil
 elseif mem.asleep then mem.asleep=nil;mem.flashAt=clock end
 local flashing=mem.flashAt~=nil and clock-mem.flashAt<FLASH+FADE
 if mem.flashAt and not flashing then mem.flashAt=nil end

 local alertFrom=tonumber(source:GetAttribute('AlertFrom')) or 0
 local alertUntil=tonumber(source:GetAttribute('AlertUntil')) or 0
 local alerting=now>=alertFrom and now<alertUntil
 local thinking=state=='Thinking' and now<(tonumber(source:GetAttribute('ThinkUntil')) or 0)
 -- (Owner, Nov 29 later: battery lives in the HUD's Drones list now, so
 -- the icon only shows AS a drone heads off to recharge, then charges.)
 local low=cap>0 and (state=='Drowsy' or state=='ToCharge')
 local show=alerting and 'alert' or thinking and 'think' or (napping or flashing) and 'charge' or low and 'low' or nil
 if not show then hide(drone);rig=drone.workStatus;if rig then rig.shown=nil end;return end

 if not rig then rig=new(adornee);drone.workStatus=rig end
 rig.drawn=drone.statusLevel or level
 if rig.gui.Adornee~=adornee then rig.gui.Adornee=adornee;rig.gui.Parent=adornee end
 rig.gui.Enabled=true
 rig.gui.StudsOffsetWorldSpace=Vector3.yAxis*(adornee.Size.Y*.5+1.9+(drone.statusLift or 0))
 if rig.shown~=show then rig.shown=show;rig.shownAt=clock end
 local age=clock-(rig.shownAt or clock)
 rig.alert.Visible=show=='alert'
 rig.spinner.Visible=show=='think'
 rig.battery.Visible=show=='charge' or show=='low'

 if show=='alert' then
  -- A pop with a springy overshoot, a small bob, a fade at the end.
  local pop=reducedMotion and 1 or 1+math.exp(-age*9)*math.sin(age*26)*.45-math.exp(-age*30)*.6
  rig.alertScale.Scale=math.max(.2,pop)
  local left=alertUntil-now
  local fade=math.clamp(1-left/.12,0,1)
  rig.alert.TextTransparency=fade;rig.alertInk.Transparency=fade
  rig.alert.Position=UDim2.new(.5,0,.5,reducedMotion and 0 or -math.abs(math.sin(age*7))*2)
 elseif show=='think' then
  local step=reducedMotion and 0 or math.floor(now*12)%#rig.ticks
  if step~=rig.spinnerStep then
   rig.spinnerStep=step
   for i,tick in ipairs(rig.ticks) do
    local back=(step-i+1)%#rig.ticks
    tick.BackgroundTransparency=back==0 and 0 or back==1 and .3 or back==2 and .55 or .82
   end
  end
 elseif show=='charge' then
  local fade,white=0,0
  if mem.flashAt then
   local t=clock-mem.flashAt
   white=t<FLASH and 1 or math.max(0,1-(t-FLASH)/FADE*1.6)
   fade=math.clamp((t-FLASH)/FADE,0,1)
   rig.batteryScale.Scale=reducedMotion and 1 or 1+.28*math.exp(-t*10)
   level=1
  else
   rig.batteryScale.Scale=1
   -- (The bar filling now has a soft pulse, like something charging.)
   white=(reducedMotion or reducedFlashing) and 0 or .18*(.5+.5*math.sin(clock*5))
  end
  paintBattery(rig,level,GO_TOP,GO_BOTTOM,fade,white)
 else
  -- Low: it comes in (grows and fades in), then drains smoothly.
  local k=reducedMotion and 1 or math.clamp(age/APPEAR,0,1)
  local e=1-(1-k)^3
  rig.batteryScale.Scale=.4+.6*e+(reducedMotion and 0 or .15*math.sin(k*math.pi))
  local u=math.clamp(level/LOW,0,1)
  local top=LOW_TOP:Lerp(GOLD_TOP,u)
  local bottom=LOW_BOTTOM:Lerp(GOLD_BOTTOM,u)
  paintBattery(rig,rig.drawn,top,bottom,1-e,0)
 end
end
return Status
