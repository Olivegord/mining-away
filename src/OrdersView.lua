-- The order log on screen (Shops.Orders; owner, Dec 1: "do order, and take a
-- page from bee swarms quests"). Down the right edge: ORDERS, then each
-- order's name (the Foreman's line in gold, the day's three in blue), its
-- tasks with their counts and a thin bar each, and a green CLAIM block when
-- every task is done. Words float (Flat.label: Builder Sans heavy, an ink
-- outline, no box); the only blocks are the bars, the fold button and CLAIM.
-- The server owns the counts and sends them as the attribute MA_Orders; a
-- finished one pops its name and reward in the middle of the screen
-- (MA_OrderDone).
local Players=game:GetService('Players')
local Http=game:GetService('HttpService')
local Flat=Shops.Flat
local Orders=Shops.Orders
local V={}
V.WIDTH=248
V.BAR=180
V.TASK=34
V.MAX_OPEN=3 -- orders under way shown at once with MORE open
local GOLD=Flat.VIVID.cash
local SKY=Flat.VIVID.sky
-- (The rock folk's quests, Shops.RockFolk: a warm stone tint.)
local STONE=Color3.fromRGB(196,164,128)
V.MAX_ROCKS=2 -- rock quests under way shown with MORE open (done ones always show)
local GO=Flat.VIVID.go
local WHITE=Color3.new(1,1,1)

function V.new(o: any)
 local player=o.player or Players.LocalPlayer
 local gui=Instance.new('ScreenGui');gui.Name='Orders';gui.ResetOnSpawn=false;gui.DisplayOrder=3
 gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=player:WaitForChild('PlayerGui')
 local root=Flat.new('Frame',gui,{Name='Log',BackgroundTransparency=1,AnchorPoint=Vector2.new(1,0),
  Position=UDim2.new(1,-16,0,176),Size=UDim2.fromOffset(V.WIDTH,400)})
 local scale=Instance.new('UIScale');scale.Parent=root
 local function fit()
  local cam=workspace.CurrentCamera
  local h=cam and cam.ViewportSize.Y or 900
  scale.Scale=hosted and 1 or math.clamp(h/700,.7,1)
 end
 fit()
 if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal('ViewportSize'):Connect(fit) end
 local body=Flat.new('Frame',root,{Name='Body',BackgroundTransparency=1,Size=UDim2.fromScale(1,1)})
 -- (Owner, Dec 3: "order should be a square button that is decently large,
 -- and when clicked the bars appear below it".) The HUD's ORDERS button
 -- (TacticalHUD menu) takes this list in under itself: host(parent), and
 -- shows it while open. Folded: the order you are on and any CLAIM; MORE
 -- at its foot opens the rest.
 local folded=true
 local hosted=false
 local height,ready=0,0
 local render
 -- (Owner, Dec 7 later: each line on a small see-through glass tag, dark
 -- words, no outline; a colour that means something tints the glass.)
 local function words(text: string,size: number,color: Color3,y: number,h: number): TextLabel
  local t=Flat.label(body,text,size,color,{Size=UDim2.fromOffset(V.WIDTH,h),Position=UDim2.fromOffset(0,y),
   TextXAlignment=Enum.TextXAlignment.Right,TextTruncate=Enum.TextTruncate.AtEnd})
  Flat.tag(t,{tint=color~=WHITE and color or nil})
  return t
 end
 -- (Owner, Dec 3: "still tiny text ... the quest bars could be taller, as
 -- there is plenty of verticle space".) A task is one tall bar: its words
 -- on the left and its count on the right, inside it, the fill behind.
 -- need: the targets when they differ from the tasks' (a rock quest's).
 local function bars(def: any,prog: {number},need: {number}?,y: number): number
  for i,task in ipairs(def.tasks) do
   local n=need and need[i] or task.n
   local have=math.min(n,math.floor(prog[i] or 0))
   local full=have>=n
   -- (Blind playtest, Dec 5: "Buy a Trench Spade 1/2", half done before
   -- anything was bought. A dig depth is a level you are on, from 1: the
   -- task is one purchase, so it reads 0/1 and then 1/1.)
   local shownHave,shownN=have,n
   if task.kind=='depth' then shownHave,shownN=full and 1 or 0,1 end
   -- (Soft, Dec 7: the bar is a pill and so is its fill, which shares its
   -- left end; the words are bigger.)
   local track=Flat.block(body,Color3.fromRGB(20,22,30),{Size=UDim2.fromOffset(V.WIDTH,V.TASK),Position=UDim2.fromOffset(0,y),BackgroundTransparency=.35})
   Flat.round(track,'pill')
   if shownHave>0 then
    local fill=Flat.block(track,full and GO or Color3.fromRGB(40,170,96),{Size=UDim2.new(shownHave/shownN,0,1,0)})
    Flat.round(fill,'pill')
   end
   local count=task.kind=='sell' and (Flat.money(shownHave)..'/'..Flat.money(shownN)) or string.format('%d/%d',shownHave,shownN)
   Flat.text(track,task.text or Shops.RockFolk.text(task),18,WHITE,{FontFace=Flat.SANS_BOLD,Position=UDim2.fromOffset(14,0),Size=UDim2.new(1,-84,1,0),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=track.ZIndex+2})
   Flat.text(track,count,18,WHITE,{FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Right,Position=UDim2.new(1,-82,0,0),Size=UDim2.fromOffset(68,V.TASK),ZIndex=track.ZIndex+2})
   y+=V.TASK+6
  end
  return y+6
 end
 local shownDone: {[string]:boolean}={}
 render=function()
  body:ClearAllChildren()
  height,ready=0,0
  local raw=player:GetAttribute('MA_Orders')
  local ok,state=pcall(function() return Http:JSONDecode(raw) end)
  if not ok or type(state)~='table' or type(state.story)~='number' then return end
  local y=0
  local shown=0
  local list=Orders.list(state,player.UserId)
  local open=0
  for _,entry in ipairs(list) do
   if entry.claimed then continue end
   open+=1
   local done=Orders.complete(entry)
   if done then ready+=1 end
   if folded and not done and shown>0 then continue end
   -- (Playtest, Dec 6: open, the list ran off the bottom of the screen.)
   if not done and shown>=V.MAX_OPEN then continue end
   if not done then shown+=1 end
   local def=entry.def
   words(def.title,22,def.daily and SKY or GOLD,y,28);y+=32
   -- (Playtest, Dec 6: nothing said what an order pays until it was done.)
   if not done then
    local reward=def.reward or {}
    local pays=reward.cash and Flat.money(reward.cash) or ''
    local item=reward.item and Shops.Items.ITEMS[reward.item]
    if item then pays=pays..(pays~='' and '  +  ' or '')..(reward.count or 1)..' '..item.short end
    if pays~='' then words(pays,17,GOLD,y,22);y+=27 end
   end
   if done then
    local reward=def.reward or {}
    local text='CLAIM '..Flat.money(reward.cash or 0)
    local key=entry.key
    local claim=Flat.button(body,{size=UDim2.fromOffset(V.BAR,48),pos=UDim2.fromOffset(V.WIDTH-V.BAR,y),color=GO,mesh='mint',
     text=text,textSize=22,textColor=Flat.C.coal,onClick=function(self)
      self.set('...',nil,nil,false)
      o.send('ClaimOrder',{key=key})
     end})
    -- a small hop the first time it is ready
    if not shownDone[key..def.title] then
     shownDone[key..def.title]=true
     claim.root.Position=UDim2.fromOffset(V.WIDTH-V.BAR,y+10)
     Flat.tween(claim.root,.28,{Position=UDim2.fromOffset(V.WIDTH-V.BAR,y)},Enum.EasingStyle.Back,Enum.EasingDirection.Out)
    end
    y+=56
   else
    -- (Owner, Dec 3: "still tiny text ... the quest bars could be taller, as
    -- there is plenty of verticle space".) A task is one tall bar: its words
    -- on the left and its count on the right, inside it, the fill behind.
    y=bars(def,entry.prog,nil,y)
   end
  end
  -- The rock folk's quests (Shops.RockFolk): the rock's name and the
  -- quest's. One that is done is turned in at its rock, so instead of
  -- CLAIM it says where to go.
  local okRocks,rocks=pcall(function() return Http:JSONDecode(player:GetAttribute('MA_Rocks')) end)
  local rockShown=0
  for _,entry in ipairs(okRocks and Shops.RockFolk.list(rocks,player.UserId) or {}) do
   open+=1
   if not entry.done and (folded or rockShown>=V.MAX_ROCKS) then continue end
   if not entry.done then rockShown+=1 end
   words(entry.rock.name..' · '..entry.def.title,22,STONE,y,28);y+=32
   if entry.done then
    words('Done! Back to '..entry.rock.name,18,GO,y,24);y+=32
   else
    y=bars(entry.def,entry.prog,entry.need,y)
   end
  end
  if open==0 then
   words(state.story>#Orders.STORY and 'All done today' or 'No orders',18,WHITE,y,26);y+=28
  end
  if open>1 then
   Flat.button(body,{size=UDim2.fromOffset(84,32),pos=UDim2.fromOffset(V.WIDTH-84,y),color=Flat.C.coal,text=folded and 'MORE' or 'LESS',textSize=16,
    onClick=function() folded=not folded;render() end})
   y+=36
  end
  height=y
 end
 for _,name in ipairs({'MA_Orders','MA_Rocks'}) do
  player:GetAttributeChangedSignal(name):Connect(function()
   local fine,why=pcall(render)
   if not fine then warn('[Orders] '..tostring(why)) end
  end)
 end
 pcall(render)

 -- A finished order: its name and reward, big, in the middle, then gone.
 player:GetAttributeChangedSignal('MA_OrderDone'):Connect(function()
  local raw=player:GetAttribute('MA_OrderDone')
  if type(raw)~='string' then return end
  local title,cash=string.match(raw,'^(.-)|(%d+)|')
  if not title then return end
  local pop=Flat.new('Frame',gui,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,.34,0),Size=UDim2.fromOffset(600,120)})
  local name=Flat.label(pop,string.upper(title),50,WHITE,{Size=UDim2.new(1,0,0,60)})
  Flat.shine(name,GOLD)
  local pay=Flat.label(pop,'ORDER DONE  +$'..cash,28,GOLD,{Size=UDim2.new(1,0,0,34),Position=UDim2.fromOffset(0,64)})
  local grow=Instance.new('UIScale');grow.Scale=.6;grow.Parent=pop
  Flat.tween(grow,.22,{Scale=1},Enum.EasingStyle.Back,Enum.EasingDirection.Out)
  task.delay(1.5,function()
   if not pop.Parent then return end
   Flat.tween(pop,.5,{Position=UDim2.new(.5,0,.28,0)})
   for _,t in ipairs({name,pay}) do
    Flat.tween(t,.5,{TextTransparency=1})
    local stroke=t:FindFirstChildOfClass('UIStroke');if stroke then Flat.tween(stroke,.5,{Transparency=1}) end
   end
   task.delay(.55,function() pop:Destroy() end)
  end)
 end)
 return {gui=gui,render=render,root=root,height=function() return height end,ready=function() return ready end,
  host=function(parent)
   hosted=true;root.Parent=parent;root.AnchorPoint=Vector2.zero;root.Visible=false;scale.Scale=1
   root.ZIndex=parent.ZIndex+1;pcall(render)
  end}
end
return V
