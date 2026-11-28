-- The pull minigame (owner, Nov 28: "once you start pulling yourself and
-- make the line taut, there should be a ui prompt to pull! this enters the
-- player into a pulling minigame ... (look at roblox charts games, i think
-- fish it ui might be a good one to take) once the player enters the pulling
-- minigame the camera animates so that is shows both the player and the
-- rock on the same line (so on screen space the rock is above the player) if
-- you do good on this minigame, your drones slowly join in, shooting their
-- grapple hooks with force. this mini game continues for the three breaks
-- then it releases ... the three pauses are also when the modifiers are
-- applied ... a clipped carasol that spins super fast with motion blur and
-- lands on a modifer pretty quickly (so lots of drag on that) this needs
-- ticking sound effects and also a land sound effect ... text beneath it
-- that says the odds ... not three times but depends on your performance
-- in the mini game ... each consectutive break this ui effect lasts a little
-- longer ... the player and drones fall back and then as the player stands
-- up the camera animates back to usual").
--
-- Part of GemNodeView (GeodeGame(GV, Nodes, Mods, ModFX) adds the methods).
-- The reel is the chart fishing games' (Fisch, Fish It): a bar with the
-- geode jerking along it and your grip zone, which rises while you hold (E,
-- the mouse, a touch, R2) and sinks when you let go. Keep the geode in the
-- zone and the break bar fills; let it slip and the bar drains and the strain
-- grows. A full bar is a break (the server rolls a modifier; a clean round
-- rolls with luck x2); full strain, or the last break, ends the pull. The
-- longer you hold it in the zone the more drones join, each one widening
-- the zone and filling the bar faster.
return function(GV,Nodes,Mods,ModFX)
 local Players=game:GetService('Players')
 local UIS=game:GetService('UserInputService')
 local RunService=game:GetService('RunService')
 local TweenService=game:GetService('TweenService')
 local R=Nodes.ROPE
 local SOOT=Color3.fromRGB(78,73,72)
 local DEEP=Color3.fromRGB(52,48,47)
 local BONE=Color3.fromRGB(246,244,243)
 local MINT=Color3.fromRGB(122,226,168)
 local EMBER=Color3.fromRGB(255,128,88)
 local BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
 local HEAVY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Heavy)
 local KEYS={[Enum.KeyCode.E]=true,[Enum.KeyCode.DPadUp]=true,[Enum.KeyCode.ButtonR2]=true,[Enum.KeyCode.Space]=false}
 -- Tuning, in track lengths (the bar is 1 long) and seconds.
 local T={
  ZONE=.3,ZONE_CREW=.025,ZONE_ROUND=.025,ZONE_MIN=.15, -- the grip zone's width
  PUSH=3.4,FALL=2.7,BOUNCE=.35, -- it rises while you hold, sinks when you do not
  FILL=.4,FILL_CREW=.1,DRAIN=.16, -- the break bar
  STRAIN=.22,STRAIN_ROUND=.1,EASE=.07, -- strain grows while it slips
  SPRING=14,DAMP=5.2,STEP={.35,1.1},ROUND=.13, -- the geode's jerks
  JOIN={1.2,3,5,7.5,10,13,16,20}, -- seconds held in the zone before each drone joins
  PERFECT=.95, -- a round this clean rolls with luck x2
  CAMERA_IN=.7,CAMERA_OUT=.75,
 }
 local function ease(u) u=math.clamp(u,0,1);return u*u*(3-2*u) end
 local function flat(v) return Vector3.new(v.X,0,v.Z) end
 local function block(parent,name,color,x,y,w,h)
  local f=Instance.new('Frame');f.Name=name;f.BorderSizePixel=0;f.BackgroundColor3=color
  f.Position=UDim2.fromOffset(x,y);f.Size=UDim2.fromOffset(w,h);f.Parent=parent
  return f
 end
 local function text(parent,name,str,size,font,color)
  local t=Instance.new('TextLabel');t.Name=name;t.BackgroundTransparency=1;t.FontFace=font or BOLD;t.TextSize=size
  t.TextColor3=color or BONE;t.Text=str;t.Parent=parent
  return t
 end

 -- The screen: the PULL prompt, the reel panel, the carousel. Flat squares,
 -- mesh gradients on the surfaces (Flat.mesh), few words.
 function GV:gameUI()
  if self.gameGui then return self.gameGui end
  local me=Players.LocalPlayer
  local gui=Instance.new('ScreenGui');gui.Name='GeodePull';gui.ResetOnSpawn=false;gui.DisplayOrder=20;gui.IgnoreGuiInset=false
  gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
  local mesh=self.ctx.mesh
  local function surface(frame,kind) if mesh then pcall(mesh,frame,kind,{ZIndex=0}) end end
  -- PULL: a mint block with the key under the word.
  local prompt=Instance.new('TextButton');prompt.Name='PullPrompt';prompt.AutoButtonColor=false;prompt.Text='';prompt.BorderSizePixel=0
  prompt.BackgroundColor3=MINT;prompt.AnchorPoint=Vector2.new(.5,1);prompt.Position=UDim2.new(.5,0,1,-176);prompt.Size=UDim2.fromOffset(200,64)
  prompt.Visible=false;prompt.Parent=gui
  surface(prompt,'mint')
  local key=block(prompt,'Key',BONE,12,12,40,40);key.ZIndex=2
  local k=text(key,'E','E',22,HEAVY,SOOT);k.Size=UDim2.fromScale(1,1);k.ZIndex=3
  local word=text(prompt,'Word','PULL',32,HEAVY,SOOT);word.Position=UDim2.fromOffset(60,0);word.Size=UDim2.new(1,-68,1,0);word.ZIndex=2
  prompt.Activated:Connect(function() if self.promptRec then self:gameStart(self.promptRec) end end)
  -- The reel panel.
  local W=528
  local panel=Instance.new('Frame');panel.Name='Reel';panel.BorderSizePixel=0;panel.BackgroundColor3=SOOT;panel.AnchorPoint=Vector2.new(.5,1)
  panel.Position=UDim2.new(.5,0,1,-92);panel.Size=UDim2.fromOffset(W,136);panel.Visible=false;panel.Parent=gui
  surface(panel,'dusk')
  local mods=Instance.new('Frame');mods.Name='Mods';mods.BackgroundTransparency=1;mods.Position=UDim2.fromOffset(8,8);mods.Size=UDim2.fromOffset(340,24);mods.ZIndex=2;mods.Parent=panel
  local list=Instance.new('UIListLayout');list.FillDirection=Enum.FillDirection.Horizontal;list.Padding=UDim.new(0,4);list.SortOrder=Enum.SortOrder.LayoutOrder;list.Parent=mods
  local breaks={}
  for i=1,Mods.MAX_BREAKS do
   local b=block(panel,'Break'..i,DEEP,W-8-(Mods.MAX_BREAKS-i+1)*20+4,12,16,16);b.ZIndex=2;breaks[i]=b
  end
  local track=block(panel,'Track',DEEP,8,40,512,40);track.ZIndex=2;track.ClipsDescendants=true
  local zone=block(track,'Zone',BONE,0,0,150,40);zone.BackgroundTransparency=.18;zone.ZIndex=3
  local marker=block(track,'Geode',Color3.fromRGB(112,101,94),0,4,32,32);marker.ZIndex=4
  local core=block(marker,'Core',BONE,8,8,16,16);core.ZIndex=5
  local hint=text(track,'Hint','HOLD',18,HEAVY,BONE);hint.Size=UDim2.fromScale(1,1);hint.TextTransparency=.35;hint.ZIndex=6
  local bar=block(panel,'Bar',DEEP,8,90,512,14);bar.ZIndex=2
  local fill=block(bar,'Fill',MINT,0,0,0,14);fill.ZIndex=3
  surface(fill,'mint')
  local strainBar=block(panel,'Strain',DEEP,8,112,512,8);strainBar.ZIndex=2
  local strain=block(strainBar,'Fill',EMBER,0,0,0,8);strain.ZIndex=3
  surface(strain,'ember')
  local flash=block(panel,'Flash',BONE,0,0,W,136);flash.BackgroundTransparency=1;flash.ZIndex=8
  -- The carousel: a clipped window of modifier tiles, a pointer above and
  -- below the middle, the landed name and its odds beneath.
  local CW=440
  local carousel=Instance.new('Frame');carousel.Name='Carousel';carousel.BackgroundTransparency=1;carousel.AnchorPoint=Vector2.new(.5,0)
  carousel.Position=UDim2.new(.5,0,.16,0);carousel.Size=UDim2.fromOffset(CW,184);carousel.Visible=false;carousel.Parent=gui
  local window=block(carousel,'Window',SOOT,0,12,CW,96);window.ClipsDescendants=true;window.ZIndex=1
  surface(window,'dusk')
  local strip=Instance.new('Frame');strip.Name='Strip';strip.BackgroundTransparency=1;strip.Size=UDim2.fromOffset(0,96);strip.ZIndex=2;strip.Parent=window
  -- (The edges fade the tiles out.)
  for side=0,1 do
   local fade=block(window,'Fade'..side,SOOT,side==0 and 0 or CW-96,0,96,96);fade.ZIndex=6
   local g=Instance.new('UIGradient');g.Rotation=side==0 and 0 or 180
   g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)});g.Parent=fade
  end
  local top=block(carousel,'PointerTop',BONE,CW/2-6,0,12,16);top.ZIndex=7
  local bottom=block(carousel,'PointerBottom',BONE,CW/2-6,104,12,16);bottom.ZIndex=7
  local nameBlock=block(carousel,'Name',SOOT,CW/2-130,124,260,36);nameBlock.ZIndex=3;nameBlock.Visible=false
  local name=text(nameBlock,'Text','',28,HEAVY,BONE);name.Size=UDim2.fromScale(1,1);name.ZIndex=4
  local oddsBlock=block(carousel,'Odds',BONE,CW/2-90,160,180,24);oddsBlock.ZIndex=3;oddsBlock.Visible=false
  local odds=text(oddsBlock,'Text','',18,BOLD,SOOT);odds.Size=UDim2.fromScale(1,1);odds.ZIndex=4
  local luck=block(carousel,'Luck',MINT,CW/2+136,124,64,36);luck.ZIndex=3;luck.Visible=false
  local luckText=text(luck,'Text','x2',22,HEAVY,SOOT);luckText.Size=UDim2.fromScale(1,1);luckText.ZIndex=4
  -- (Sized to the window: a small one gets a smaller panel.)
  local scale=Instance.new('UIScale');scale.Name='Fit';scale.Parent=gui
  gui.Parent=me and me:FindFirstChildOfClass('PlayerGui') or self.folder
  self.gameGui={gui=gui,prompt=prompt,panel=panel,mods=mods,breaks=breaks,track=track,zone=zone,marker=marker,core=core,hint=hint,
   fill=fill,strain=strain,flash=flash,carousel=carousel,window=window,strip=strip,nameBlock=nameBlock,name=name,oddsBlock=oddsBlock,
   odds=odds,luck=luck,luckText=luckText,cardW=80,CW=CW,scale=scale}
  return self.gameGui
 end

 -- Input: holding raises the grip zone (only while a pull is on).
 function GV:gameInput()
  if self.gameInputs then return end
  local function pointer(input)
   return input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch
  end
  self.gameInputs={
   UIS.InputBegan:Connect(function(input)
    local g=self.game
    if not g or UIS:GetFocusedTextBox() then return end
    if KEYS[input.KeyCode] or pointer(input) then g.holding=true;g.held=true end
   end),
   UIS.InputEnded:Connect(function(input)
    local g=self.game
    if g and (KEYS[input.KeyCode] or pointer(input)) then g.holding=false end
   end),
   UIS.WindowFocusReleased:Connect(function() if self.game then self.game.holding=false end end),
  }
 end

 function GV:gameStart(rec)
  if self.game or not rec or not rec.part.Parent then return end
  local me=Players.LocalPlayer
  self:gameUI();self:gameInput()
  if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='start'}) end
  local held=UIS:IsKeyDown(Enum.KeyCode.E) or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
  self.game={rec=rec,phase='play',round=1,progress=0,strain=0,zone=.35,zoneV=0,marker=.5,markerV=0,target=.5,retargetAt=0,
   joinTime=0,crewSent=0,roundIn=0,roundTime=0,breaksSeen=rec.part:GetAttribute('Stage') or 0,startAt=os.clock(),holding=held,held=held,shake=0}
  if me then me:SetAttribute('MA_Reeling',true) end
  local ui=self.gameGui
  ui.prompt.Visible=false
  for _,c in ipairs(ui.mods:GetChildren()) do if c:IsA('GuiObject') then c:Destroy() end end
  for _,b in ipairs(ui.breaks) do b.BackgroundColor3=DEEP end
  ui.panel.Visible=true;ui.panel.Position=UDim2.new(.5,0,1,-40)
  TweenService:Create(ui.panel,TweenInfo.new(.35,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(.5,0,1,-92)}):Play()
  if self.ctx.audio then self.ctx.audio:play('geode_windup',rec.part.Position,{level=.6,pitch=.9}) end
 end
 function GV:gameEnd()
  local me=Players.LocalPlayer
  if me then me:SetAttribute('MA_Reeling',nil) end
  local cam=workspace.CurrentCamera
  if cam and self.game and self.game.cam then cam.CameraType=Enum.CameraType.Custom end
  self.game=nil
  local ui=self.gameGui
  if ui then ui.panel.Visible=false;ui.carousel.Visible=false end
 end

 -- The carousel for break `k`: every modifier, round and round, a fast
 -- spin that drags to a stop on `bit`; ticks as tiles pass the pointer, a
 -- thump when it lands, then its name and "1 in N" under it.
 function GV:gameSpin(k,bit,oneIn,luck)
  local ui=self.gameGui
  local g=self.game
  local m=Mods.BY_BIT[bit]
  if not ui or not g or not m then return end
  for _,c in ipairs(ui.strip:GetChildren()) do c:Destroy() end
  local n=#Mods.LIST
  local cycles=3+k
  local cards={}
  for i=0,(cycles+1)*n-1 do
   local mod=Mods.LIST[i%n+1]
   local card=Instance.new('Frame');card.Name='Card';card.BackgroundTransparency=1;card.Size=UDim2.fromOffset(72,72)
   card.Position=UDim2.fromOffset(i*ui.cardW,12);card.ZIndex=2;card.Parent=ui.strip
   local smear=Instance.new('Frame');smear.Name='Smear';smear.BorderSizePixel=0;smear.BackgroundColor3=Mods.color(mod);smear.BackgroundTransparency=1
   smear.AnchorPoint=Vector2.new(.5,.5);smear.Position=UDim2.fromScale(.5,.5);smear.Size=UDim2.fromOffset(72,56);smear.ZIndex=2;smear.Parent=card
   local tile=ModFX.tile(card,mod,72);tile.ZIndex=3;tile.Position=UDim2.fromOffset(0,0)
   for _,d in ipairs(tile:GetDescendants()) do if d:IsA('GuiObject') then d.ZIndex=4 end end
   cards[i+1]={card=card,smear=smear,tile=tile,label=tile:FindFirstChildOfClass('TextLabel')}
  end
  local target=cycles*n+(m.index-1)
  g.spin={at=os.clock(),T=Mods.spinTime(k),D=target*ui.cardW,cards=cards,last=0,lastTick=0,bit=bit,oneIn=oneIn,luck=luck,k=k,target=target}
  ui.nameBlock.Visible=false;ui.oddsBlock.Visible=false;ui.luck.Visible=false
  ui.carousel.Visible=true;ui.carousel.Position=UDim2.new(.5,0,.16,-24)
  TweenService:Create(ui.carousel,TweenInfo.new(.25,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(.5,0,.16,0)}):Play()
 end
 function GV:gameSpinStep(clock)
  local ui=self.gameGui;local g=self.game;local s=g and g.spin
  if not s then return true end
  local u=math.clamp((clock-s.at)/s.T,0,1)
  local x=s.D*(1-(1-u)^4)
  local speed=s.D*4*(1-u)^3/s.T -- pixels a second
  ui.strip.Position=UDim2.fromOffset(ui.CW/2-36-x,0)
  -- Motion blur: a smear of each tile's colour, wider and the tile fainter
  -- the faster it runs.
  local smear=math.min(240,speed*.022)
  local fade=math.clamp(speed/9000,0,.7)
  local first=math.max(1,math.floor(x/ui.cardW)-3)
  for i=first,math.min(#s.cards,first+8) do
   local c=s.cards[i]
   c.smear.Size=UDim2.fromOffset(72+smear,56);c.smear.BackgroundTransparency=smear>4 and .55+.3*fade or 1
   c.tile.BackgroundTransparency=fade
   if c.label then c.label.TextTransparency=math.clamp(fade*1.3,0,1) end
  end
  -- Ticks as each tile passes the pointer (the cue has its own cooldown).
  local idx=math.floor((x+ui.cardW*.5)/ui.cardW)
  if idx~=s.last then
   s.last=idx
   if self.ctx.audio and clock-s.lastTick>.03 then s.lastTick=clock;self.ctx.audio:play('click',nil,{level=.55+.4*(1-u),pitch=1.15+.5*(1-u)}) end
  end
  if u>=1 and not s.landed then
   s.landed=true
   local m=Mods.BY_BIT[s.bit]
   local landed=s.cards[s.target+1]
   if landed then
    landed.tile.Size=UDim2.fromOffset(84,84);landed.tile.Position=UDim2.fromOffset(-6,-6)
    TweenService:Create(landed.tile,TweenInfo.new(.35,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Size=UDim2.fromOffset(72,72),Position=UDim2.fromOffset(0,0)}):Play()
   end
   ui.name.Text=string.upper(m.name);ui.nameBlock.BackgroundColor3=Mods.color(m):Lerp(SOOT,.55);ui.nameBlock.Visible=true
   ui.odds.Text=Mods.oddsText(s.oneIn);ui.oddsBlock.Visible=true
   ui.luck.Visible=(s.luck or 1)>=1.95
   ui.nameBlock.Position=UDim2.fromOffset(ui.CW/2-130,132)
   TweenService:Create(ui.nameBlock,TweenInfo.new(.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.fromOffset(ui.CW/2-130,124)}):Play()
   if self.ctx.audio then
    self.ctx.audio:play('pack_land',nil,{level=.9,pitch=1.1})
    self.ctx.audio:play('gem_reveal',nil,{level=.6+math.min(.4,s.oneIn/200),pitch=1.15-math.min(.3,s.oneIn/400)})
   end
   -- The tile joins the row of what this ore has.
   local tile=ModFX.tile(ui.mods,m,24);tile.LayoutOrder=s.k
  end
  if clock-s.at>=s.T+Mods.HOLD then
   ui.carousel.Visible=false
   g.spin=nil
   return true
  end
  return false
 end

 -- The camera (Scriptable while you pull): behind you and up, looking down
 -- the line to the geode, so on screen it sits above you. It eases in, and
 -- out again to where it was once you are back on your feet.
 function GV:gameCamera(g,clock,serverNow)
  local cam=workspace.CurrentCamera
  local me=Players.LocalPlayer
  local root=me and me.Character and me.Character:FindFirstChild('HumanoidRootPart')
  if not cam or not root then return true end
  if not g.cam then
   g.cam={from=cam.CFrame,at=clock,offset=cam.CFrame.Position-root.Position,look=cam.CFrame.LookVector}
  end
  if cam.CameraType~=Enum.CameraType.Scriptable then cam.CameraType=Enum.CameraType.Scriptable end
  local rec=g.rec;local part=rec.part
  local flyAt=part.Parent and part:GetAttribute('FlyAt') or 0
  local to=part.Parent and part:GetAttribute('FlyTo')
  local rock=(flyAt>0 and typeof(to)=='Vector3') and to or (rec.frame and rec.frame.Position or part.Position)
  local P=root.Position
  local away=flat(P-rock)
  local d=away.Magnitude>1 and away.Unit or -flat(root.CFrame.LookVector).Unit
  local span=math.clamp(away.Magnitude,6,40)
  -- (Low and close enough that you stand just above the reel panel, the
  -- geode further up the screen beyond you.)
  local eye=P+d*(8+span*.18)+Vector3.yAxis*(4.5+span*.1)
  local look=P:Lerp(Vector3.new(rock.X,math.max(rock.Y,P.Y-6),rock.Z),.3)+Vector3.yAxis*1.2
  local cf=CFrame.lookAt(eye,look)
  -- A kick on every break and the landing.
  g.shake=math.max(0,(g.shake or 0)-clock+(g.shakeClock or clock));g.shakeClock=clock
  if g.shake>0 and not self:reduced() then
   local t=clock*40;local a=g.shake*.6
   cf*=CFrame.Angles(math.noise(t,.3)*a*.05,math.noise(.7,t)*a*.05,math.noise(t,1.9)*a*.03)
  end
  if g.out then
   local home=CFrame.lookAt(P+g.cam.offset,P+g.cam.offset+g.cam.look)
   local u=ease((clock-g.out)/T.CAMERA_OUT)
   cam.CFrame=g.outFrom:Lerp(home,u)
   return u>=1
  end
  local u=ease((clock-g.cam.at)/T.CAMERA_IN)
  g.camFrame=g.cam.from:Lerp(cf,u)
  cam.CFrame=g.camFrame
  return false
 end

 -- One frame (from GV:stepRope): the prompt when your line is taut, else
 -- the pull itself.
 function GV:gameStep(mine,clock,dt,serverNow)
  local g=self.game
  if not g then
   local rec=mine and mine.rec
   local part=rec and rec.part
   local ready=part~=nil and part:GetAttribute('Taut')==true and (part:GetAttribute('FlyAt') or 0)==0 and part:GetAttribute('Game')~=true
   self.promptRec=ready and rec or nil
   if ready or self.gameGui then
    local ui=self:gameUI()
    if ui.prompt.Visible~=ready then
     ui.prompt.Visible=ready
     if ready then
      ui.prompt.Size=UDim2.fromOffset(168,52)
      TweenService:Create(ui.prompt,TweenInfo.new(.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Size=UDim2.fromOffset(200,64)}):Play()
      if self.ctx.audio then self.ctx.audio:play('parcel_latch',nil,{level=.5,pitch=1.2}) end
     end
    end
   end
   return
  end
  local ui=self.gameGui
  local cam=workspace.CurrentCamera
  if cam then ui.scale.Scale=math.clamp(cam.ViewportSize.Y/860,.62,1.1) end
  local rec=g.rec;local part=rec.part
  -- The rope went (it snapped, the chunk went) before it flew: just stop.
  local flyAt=part.Parent and (part:GetAttribute('FlyAt') or 0) or 0
  if g.phase~='finale' and (not part.Parent or (part:GetAttribute('RopedBy') or 0)==0) and flyAt==0 then
   g.phase='finale';g.finaleAt=clock;g.aborted=true
  end
  -- A new break from the server: spin for its modifier.
  local stage=part.Parent and (part:GetAttribute('Stage') or 0) or 0
  if stage>g.breaksSeen then
   g.breaksSeen=stage
   local bits=Mods.parse(part:GetAttribute('Mods'));local odds=Mods.parse(part:GetAttribute('ModOdds'))
   local b=ui.breaks[stage];if b then b.BackgroundColor3=MINT end
   g.shake=1.1;g.shakeClock=clock
   ui.flash.BackgroundTransparency=.4
   TweenService:Create(ui.flash,TweenInfo.new(.35),{BackgroundTransparency=1}):Play()
   if bits[stage] then self:gameSpin(stage,bits[stage],odds[stage] or 1,part:GetAttribute('Luck') or 1) end
   if g.phase=='wait' or g.phase=='play' then g.phase='pause' end
  end
  local crew=0
  for _,c in pairs(self.crew) do if c.rec==rec and c.seen and clock-c.seen<.4 then crew+=1 end end
  g.crewOn=crew
  if g.phase=='play' then
   -- The grip zone and the geode on the bar.
   local width=math.max(T.ZONE_MIN,T.ZONE+T.ZONE_CREW*crew-T.ZONE_ROUND*(g.round-1))
   -- (Studio test hook: the LocalPlayer attribute GeodeAutoPlay = breaks to play cleanly
   -- before letting go, so a recording runs the whole pull.)
   local auto=RunService:IsStudio() and tonumber(Players.LocalPlayer:GetAttribute('GeodeAutoPlay'))
   if auto then g.holding=g.breaksSeen<auto and g.marker>g.zone+width*.5 end
   g.zoneV+=(g.holding and T.PUSH or -T.FALL)*dt
   g.zone+=g.zoneV*dt
   if g.zone<0 then g.zone=0;g.zoneV=-g.zoneV*T.BOUNCE elseif g.zone>1-width then g.zone=1-width;g.zoneV=-g.zoneV*T.BOUNCE end
   if clock>=g.retargetAt then
    local r=Random.new()
    local jerk=r:NextNumber()<.22
    g.target=math.clamp(jerk and (g.marker<.5 and r:NextNumber(.65,.95) or r:NextNumber(.05,.35)) or g.marker+r:NextNumber(-.3,.3),.04,.96)
    g.retargetAt=clock+r:NextNumber(T.STEP[1],T.STEP[2])/(1+T.ROUND*(g.round-1))
   end
   local spring=T.SPRING*(1+T.ROUND*(g.round-1))
   g.markerV+=((g.target-g.marker)*spring-g.markerV*T.DAMP)*dt
   g.marker=math.clamp(g.marker+g.markerV*dt,0,1)
   local inZone=g.marker>=g.zone and g.marker<=g.zone+width
   g.roundTime+=dt
   if inZone then
    g.roundIn+=dt;g.joinTime+=dt
    g.progress=math.min(1,g.progress+T.FILL*(1+T.FILL_CREW*crew)*dt)
    g.strain=math.max(0,g.strain-T.EASE*dt)
   else
    g.progress=math.max(0,g.progress-T.DRAIN*dt)
    g.strain=math.min(1,g.strain+T.STRAIN*(1+T.STRAIN_ROUND*(g.round-1))*dt)
   end
   -- Drones join the longer you keep it in the zone.
   local want=0
   for _,t in ipairs(T.JOIN) do if g.joinTime>=t then want+=1 end end
   if want>g.crewSent and self.ctx.net then g.crewSent=want;self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='crew',n=want}) end
   -- The bar.
   ui.zone.Size=UDim2.fromOffset(width*512,40);ui.zone.Position=UDim2.fromOffset(g.zone*512,0)
   ui.zone.BackgroundColor3=inZone and BONE or Color3.fromRGB(214,200,196)
   ui.marker.Position=UDim2.fromOffset(g.marker*512-16,4)
   ui.core.BackgroundColor3=inZone and rec.light or rec.color
   ui.fill.Size=UDim2.fromOffset(g.progress*512,14)
   ui.strain.Size=UDim2.fromOffset(g.strain*512,8)
   ui.hint.Visible=not g.held and g.round==1
   if g.progress>=1 then
    -- A break: the server rolls; wait for it (or carry on if it says no).
    local q=g.roundTime>0 and g.roundIn/g.roundTime or 0
    if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='break',q=q}) end
    g.phase='wait';g.waitAt=clock
   elseif g.strain>=1 then
    if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='finish'}) end
    g.phase='finale';g.finaleAt=clock
   end
  elseif g.phase=='wait' then
   if clock-g.waitAt>1.5 then g.phase='play';g.progress=.85 end
  elseif g.phase=='pause' then
   if self:gameSpinStep(clock) then
    if g.breaksSeen>=Mods.MAX_BREAKS then
     if self.ctx.net then self.ctx.net:FireServer('GeodeGame',{id=rec.id,op='finish'}) end
     g.phase='finale';g.finaleAt=clock
    else
     g.phase='play';g.round+=1;g.progress=0;g.roundIn=0;g.roundTime=0
    end
   end
  end
  -- How hard the geode is fighting, for its shake (GemNodeView).
  rec.localTension=g.phase=='play' and g.progress or (g.phase=='finale' and 1 or .25)
  if g.phase=='finale' then
   rec.localTension=nil
   if ui.panel.Visible and clock-g.finaleAt>.25 then ui.panel.Visible=false end
   if g.spin then self:gameSpinStep(clock) end
   -- Back to the usual camera once you are back on your feet.
   flyAt=part.Parent and (part:GetAttribute('FlyAt') or 0) or 0
   local up=g.aborted or (flyAt>0 and serverNow>flyAt+1.55) or clock-g.finaleAt>12
   if up and not g.out then g.out=clock;g.outFrom=workspace.CurrentCamera.CFrame end
   if flyAt>0 and not g.landShook and serverNow>=(part:GetAttribute('LandAt') or 1e18) then g.landShook=true;g.shake=1.4;g.shakeClock=clock end
  end
  if self:gameCamera(g,clock,serverNow) then self:gameEnd() end
 end
end
