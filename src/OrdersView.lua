-- The order log on screen (Shops.Orders; owner, Dec 1: "do order, and take a
-- page from bee swarms quests"). Under the HUD's ORDERS square: one pale,
-- softly rounded card an order (owner, Dec 10, of the buy card: "this right
-- here is the ultimate ui ... no flavor text. clear heiracrhy ... no weird
-- outline. good corner radius ... get that everywhere"; of the rest: "too
-- much text and just elements"). A card says each thing once: the order's
-- name, what it pays as a figure, a pill a task (its words, its count, the
-- fill behind), and when every task is done one green CLAIM with the pay
-- on it. No outline, no second line, nothing under 20 px.
-- The server owns the counts and sends them as the attribute MA_Orders; a
-- finished one pops its name and reward in the middle of the screen
-- (MA_OrderDone).
local Players=game:GetService('Players')
local Http=game:GetService('HttpService')
local TextService=game:GetService('TextService')
local Flat=Shops.Flat
local Orders=Shops.Orders
local V={}
V.WIDTH=248 -- the HUD column it hangs under (TacticalHUD's right menu)
V.CARD=280 -- a card: a little wider, out to the left, so a task's words fit
V.PAD=16
V.CORNER=28
V.TASK=36
V.MAX_OPEN=3 -- orders under way shown at once with MORE open
local GOLD=Flat.VIVID.cash
local SKY=Flat.VIVID.sky
-- (The rock folk's quests, Shops.RockFolk: a warm stone tint.)
local STONE=Color3.fromRGB(196,164,128)
V.MAX_ROCKS=2 -- rock quests under way shown with MORE open (done ones always show)
local GO=Flat.VIVID.go
local WHITE=Color3.new(1,1,1)
local INK=Flat.INK
local PAY=Flat.TAG_INK.gold -- a figure of money on a pale card
local DONE=Flat.TAG_INK.go
-- Bold words' width and height at `size` (wrapped at `width` when given).
local function measure(text: string,size: number,width: number?): (number,number)
 local ok,m=pcall(function() return TextService:GetTextSize(text,size,Enum.Font.BuilderSansBold,Vector2.new(width or 2000,1000)) end)
 if ok then return m.X+2,m.Y end
 local w=#text*size*.55
 if not width then return w,size*1.2 end
 return math.min(w,width),math.ceil(w/width)*size*1.2
end

function V.new(o: any)
 local player=o.player or Players.LocalPlayer
 local gui=Instance.new('ScreenGui');gui.Name='Orders';gui.ResetOnSpawn=false;gui.DisplayOrder=3
 gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=player:WaitForChild('PlayerGui')
 local root=Flat.new('Frame',gui,{Name='Log',BackgroundTransparency=1,AnchorPoint=Vector2.new(1,0),
  Position=UDim2.new(1,-16,0,176),Size=UDim2.fromOffset(V.WIDTH,400)})
 local scale=Instance.new('UIScale');scale.Parent=root
 -- (Declared before fit reads it: hosted, the HUD's column scales the list.)
 local hosted=false
 local function fit()
  local cam=workspace.CurrentCamera
  local h=cam and cam.ViewportSize.Y or 900
  scale.Scale=hosted and 1 or math.clamp(h/700,.7,1)
 end
 fit()
 if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal('ViewportSize'):Connect(fit) end
 -- (The cards keep the column's right edge and run out to its left.)
 local body=Flat.new('Frame',root,{Name='Body',BackgroundTransparency=1,Position=UDim2.fromOffset(V.WIDTH-V.CARD,0),Size=UDim2.new(0,V.CARD,1,0)})
 -- (Owner, Dec 3: "order should be a square button that is decently large,
 -- and when clicked the bars appear below it".) The HUD's ORDERS button
 -- (TacticalHUD menu) takes this list in under itself: host(parent), and
 -- shows it while open. Folded: the order you are on and any CLAIM; MORE
 -- at its foot opens the rest.
 local folded=true
 local height,ready=0,0
 local render
 local INNER=V.CARD-V.PAD*2
 -- A card: pale, soft corners, no outline (owner, Dec 10); a colour that
 -- means something (the Foreman's gold, a day's blue, a rock's stone) only
 -- tints it. Its name is the one big line; `figure` (what it pays, in
 -- `color` or money's gold) rides the same line at the right, or the next
 -- when both will not fit.
 -- Returns the card and where its contents start.
 local function card(y: number,name: string,tint: Color3,figure: string?,color: Color3?): (Frame,number)
  local c=Flat.block(body,Flat.GLASS:Lerp(tint,.14),{Name='Card',Position=UDim2.fromOffset(0,y),Size=UDim2.fromOffset(V.CARD,64),BackgroundTransparency=.06})
  Flat.round(c,V.CORNER)
  local fw=figure and math.min(INNER,(measure(figure,22))) or 0
  local beside=figure==nil or (measure(name,22))+fw+10<=INNER
  Flat.text(c,name,22,INK,{Name='Name',FontFace=Flat.HEAVY,Position=UDim2.fromOffset(V.PAD,12),
   Size=UDim2.fromOffset((beside and figure) and INNER-fw-10 or INNER,28),TextTruncate=Enum.TextTruncate.AtEnd})
  if figure then
   Flat.text(c,figure,22,color or PAY,{Name='Pays',FontFace=Flat.HEAVY,TextXAlignment=beside and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left,
    Position=UDim2.fromOffset(V.PAD,beside and 12 or 40),Size=UDim2.fromOffset(INNER,28),TextTruncate=Enum.TextTruncate.AtEnd})
  end
  return c,beside and 48 or 76
 end
 local function close(c: Frame,inner: number,y: number): number
  c.Size=UDim2.fromOffset(V.CARD,inner+V.PAD-8)
  return y+inner+V.PAD
 end
 -- (Owner, Dec 3: "still tiny text ... the quest bars could be taller, as
 -- there is plenty of verticle space".) A task is one pill: its words on
 -- the left and its count on the right, inside it, the fill behind. Long
 -- words wrap to a second line and the pill grows.
 -- need: the targets when they differ from the tasks' (a rock quest's).
 local function bars(c: Frame,def: any,prog: {number},need: {number}?,y: number): number
  for i,task in ipairs(def.tasks) do
   local n=need and need[i] or task.n
   local have=math.min(n,math.floor(prog[i] or 0))
   local full=have>=n
   -- (Blind playtest, Dec 5: "Buy a Trench Spade 1/2", half done before
   -- anything was bought. A dig depth is a level you are on, from 1: the
   -- task is one purchase, so it reads 0/1 and then 1/1.)
   local shownHave,shownN=have,n
   if task.kind=='depth' then shownHave,shownN=full and 1 or 0,1 end
   local count=task.kind=='sell' and (Flat.money(shownHave)..'/'..Flat.money(shownN)) or string.format('%d/%d',shownHave,shownN)
   local what=task.text or Shops.RockFolk.text(task)
   local cw=measure(count,20)
   local room=INNER-14-8-cw-14
   local _,th=measure(what,20,room)
   local h=math.max(V.TASK,math.ceil(th)+12)
   local track=Flat.block(c,Flat.C.stone,{Name='Task',Size=UDim2.fromOffset(INNER,h),Position=UDim2.fromOffset(V.PAD,y),ClipsDescendants=true})
   Flat.round(track,V.TASK/2)
   if shownHave>0 then
    local fill=Flat.block(track,full and GO or GO:Lerp(WHITE,.3),{Name='Fill',Size=UDim2.new(shownHave/shownN,0,1,0)})
    Flat.round(fill,V.TASK/2)
   end
   Flat.text(track,what,20,INK,{FontFace=Flat.SANS_BOLD,Position=UDim2.fromOffset(14,0),Size=UDim2.new(0,room,1,0),TextWrapped=true,ZIndex=track.ZIndex+2})
   Flat.text(track,count,20,INK,{FontFace=Flat.HEAVY,TextXAlignment=Enum.TextXAlignment.Right,Position=UDim2.new(1,-14-cw,0,0),Size=UDim2.new(0,cw,1,0),ZIndex=track.ZIndex+2})
   y+=h+6
  end
  return y+2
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
   local reward=def.reward or {}
   local tint=def.daily and SKY or GOLD
   if done then
    -- (Done, the pay is said once, on the button.)
    local c,cy=card(y,def.title,tint,nil)
    local key=entry.key
    local at=UDim2.fromOffset(V.PAD,cy)
    local claim=Flat.button(c,{size=UDim2.fromOffset(INNER,48),pos=at,color=GO,mesh='mint',
     text='CLAIM '..Flat.money(reward.cash or 0),textSize=22,textColor=Flat.C.coal,font=Flat.HEAVY,onClick=function(self)
      self.set('...',nil,nil,false)
      o.send('ClaimOrder',{key=key})
     end})
    -- a small hop the first time it is ready
    if not shownDone[key..def.title] then
     shownDone[key..def.title]=true
     claim.root.Position=at+UDim2.fromOffset(0,10)
     Flat.tween(claim.root,.28,{Position=at},Enum.EasingStyle.Back,Enum.EasingDirection.Out)
    end
    y=close(c,cy+56,y)
   else
    -- (Playtest, Dec 6: nothing said what an order pays until it was done.)
    local pays=reward.cash and Flat.money(reward.cash) or ''
    local item=reward.item and Shops.Items.ITEMS[reward.item]
    if item then pays=pays..(pays~='' and ' + ' or '')..(reward.count or 1)..' '..item.short end
    local c,cy=card(y,def.title,tint,pays~='' and pays or nil)
    y=close(c,bars(c,def,entry.prog,nil,cy),y)
   end
  end
  -- The rock folk's quests (Shops.RockFolk): a card under the rock's name,
  -- which is where it is turned in; done, it says so in place of the pay
  -- and its pills are gone.
  local okRocks,rocks=pcall(function() return Http:JSONDecode(player:GetAttribute('MA_Rocks')) end)
  local rockShown=0
  for _,entry in ipairs(okRocks and Shops.RockFolk.list(rocks,player.UserId) or {}) do
   open+=1
   if not entry.done and (folded or rockShown>=V.MAX_ROCKS) then continue end
   if not entry.done then rockShown+=1 end
   local c,cy=card(y,entry.rock.name,STONE,entry.done and 'Go back' or nil,DONE)
   if entry.done then
    y=close(c,cy,y)
   else
    y=close(c,bars(c,entry.def,entry.prog,entry.need,cy),y)
   end
  end
  if open==0 then
   local c,cy=card(y,state.story>#Orders.STORY and 'All done today' or 'No orders',WHITE,nil)
   y=close(c,cy,y)
  end
  if open>1 then
   Flat.button(body,{size=UDim2.fromOffset(104,40),pos=UDim2.fromOffset(V.CARD-104,y),color=Flat.C.coal,text=folded and 'MORE' or 'LESS',textSize=20,font=Flat.HEAVY,
    onClick=function() folded=not folded;render() end})
   y+=44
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
  -- (Said once: the name, and what it paid.)
  local pay=Flat.label(pop,'+'..Flat.money(tonumber(cash)),30,GOLD,{Size=UDim2.new(1,0,0,36),Position=UDim2.fromOffset(0,64)})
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
