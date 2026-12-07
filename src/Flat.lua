-- Flat: the game's one UI language (owner, Nov 25: "UI OVERHAUL ... make all
-- the ui super flat and grid based with barely any text ... based on the
-- textures and shapes of the video, and make sure the grain texture
-- constantly refreshes like in the video ... no stupid prompts or icons for
-- everything"). The reference is a minimalist cube animation
-- (youtube.com/watch?v=EP0BJYhZMDo): warm greys from near-white to a dark
-- taupe, flat squares and bars laid on a grid, no outlines, no rounded
-- corners, and some blocks filled with film grain that changes every frame
-- (since Nov 26 the blocks also carry real mesh gradients: see gradients).
--
-- Everything here is square. Sizes snap to an 8 px unit. Text is Builder
-- Sans, large and rare: a name, a number. (Owner, Nov 25 later: "too much
-- like a sci fi ui. it needs to be more abstract and overall larger ... there
-- should be static elements of ui, not just the bg blur (which should not be
-- static) ... animate in with some of the curves and techniques in the
-- video". So: the grain ("static") lives on the blocks; behind a screen the
-- world is blurred, not grained; screens open the way the film moves:
-- blocks extend like bars, wipes reveal, squares turn in from 45 degrees,
-- all on long, soft exponential ease-outs.)
--
-- Bundled into the client as Shops.Flat (the client script has no local
-- register to spare); TacticalHUD receives it through Interface.flat.
local F={}
local RunService=game:GetService('RunService')
F.U=8
F.C={
 bone=Color3.fromRGB(246,244,243),
 paper=Color3.fromRGB(232,227,226),
 stone=Color3.fromRGB(208,201,200),
 taupe=Color3.fromRGB(168,160,159),
 ash=Color3.fromRGB(128,121,119),
 soot=Color3.fromRGB(78,73,72),
 coal=Color3.fromRGB(46,43,43),
 white=Color3.new(1,1,1),
}
local C=F.C
F.MONO=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Medium)
F.MONO_BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
F.SANS=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Medium)
F.SANS_BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
F.HEAVY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.ExtraBold)
local TS=game:GetService('TweenService')
-- The film's curve: a long exponential ease-out (fast start, a soft landing).
function F.tween(o,t,props,style,dir)
 local x=TS:Create(o,TweenInfo.new(t,style or Enum.EasingStyle.Exponential,dir or Enum.EasingDirection.Out),props);x:Play();return x
end
-- A block extends from one edge like a bar being drawn (axis 'x' or 'y';
-- from 0..1 is the anchor it grows from). Keeps the block's final size.
function F.extend(o,axis,from,t,delay)
 local size,pos,anchor=o.Size,o.Position,o.AnchorPoint
 local a=axis=='x' and Vector2.new(from,anchor.Y) or Vector2.new(anchor.X,from)
 -- Re-anchor without moving: shift the position by the anchor change.
 local d=a-anchor
 o.AnchorPoint=a
 o.Position=pos+UDim2.new(size.X.Scale*d.X,size.X.Offset*d.X,size.Y.Scale*d.Y,size.Y.Offset*d.Y)
 o.Size=axis=='x' and UDim2.new(0,0,size.Y.Scale,size.Y.Offset) or UDim2.new(size.X.Scale,size.X.Offset,0,0)
 task.delay(delay or 0,function() if o.Parent then F.tween(o,t or .55,{Size=size}) end end)
end
-- A wipe: a cover in `color` over the block slides off it (to 'left' or
-- 'right'), revealing it.
function F.wipe(o,color,t,delay,toward)
 local cover=F.new('Frame',o,{Name='Wipe',BackgroundColor3=color or C.bone,Size=UDim2.fromScale(1,1),ZIndex=o.ZIndex+40,
  AnchorPoint=Vector2.new(toward=='left' and 0 or 1,0),Position=UDim2.fromScale(toward=='left' and 0 or 1,0)})
 task.delay(delay or 0,function()
  if not cover.Parent then return end
  F.tween(cover,t or .5,{Size=UDim2.fromScale(0,1)}).Completed:Connect(function() cover:Destroy() end)
 end)
 return cover
end
-- A square turns in from 45 degrees and grows from nothing (the film's
-- opening square).
function F.turnIn(o,t,delay)
 local size=o.Size
 o.Rotation=45;o.Size=UDim2.new(0,0,0,0)
 task.delay(delay or 0,function() if o.Parent then F.tween(o,t or .5,{Rotation=0,Size=size}) end end)
end
-- The world behind a screen goes soft: a camera blur plus a pale veil.
function F.blur(on,t)
 local cam=workspace.CurrentCamera
 if not cam then return end
 local b=cam:FindFirstChild('FlatBlur')
 if not b then b=Instance.new('BlurEffect');b.Name='FlatBlur';b.Size=0;b.Parent=cam end
 F.tween(b,t or .4,{Size=on and 20 or 0})
end

function F.new(class,parent,props)
 local o=Instance.new(class)
 if o:IsA('GuiObject') then o.BorderSizePixel=0 end
 for k,v in pairs(props or {}) do o[k]=v end
 o.Parent=parent
 return o
end
local new=F.new
local function z(parent,k) return (parent and parent:IsA('GuiObject') and parent.ZIndex or 1)+(k or 1) end

-- A flat block: one colour, square, nothing else.
function F.block(parent,color,props)
 local f=new('Frame',parent,{BackgroundColor3=color or C.bone,ZIndex=z(parent)})
 for k,v in pairs(props or {}) do f[k]=v end
 return f
end
-- Mono text. bold for numbers that matter.
function F.text(parent,text,size,color,props)
 local t=new('TextLabel',parent,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text=text or '',TextSize=size or 14,
  FontFace=F.MONO,TextColor3=color or C.soot,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,ZIndex=z(parent)})
 for k,v in pairs(props or {}) do t[k]=v end
 return t
end

------------------------------------------------------------------ grain
-- One 256 px tile of per-pixel grey noise, painted once into an
-- EditableImage. Every grain surface is a clipped window onto it that
-- jumps to a random spot 24 times a second, so the grain never holds still
-- (the reference's grain is new on every frame). If the image cannot be
-- made, Roblox's own 32 px noise tile stands in.
local SIZE=256
local FALLBACK='rbxasset://textures/noise.dds'
local source=nil
local function grainSource()
 if source~=nil then return source end
 source=false
 local ok,img=pcall(function()
  local image=assert(game:GetService('AssetService'):CreateEditableImage({Size=Vector2.new(SIZE,SIZE)}))
  local buf=buffer.create(SIZE*SIZE*4)
  local rng=Random.new(1117)
  for i=0,SIZE*SIZE-1 do
   local v=rng:NextInteger(0,255)
   buffer.writeu32(buf,i*4,v+v*256+v*65536+0xFF000000)
  end
  image:WritePixelsBuffer(Vector2.zero,Vector2.new(SIZE,SIZE),buf)
  return image
 end)
 if ok and img then F.grainImage=img;source=Content.fromObject(img) end
 return source
end
local live=setmetatable({},{__mode='k'})
F.live=live
-- alpha: how much grain shows (0 none, 1 pure noise). Returns the clip frame
-- and the noise image (set img.ImageTransparency to fade it).
-- (Owner, Dec 3: "remove all the grain texture". Nothing draws it now: the
-- two objects are still returned, hidden, for the callers that fade them.)
function F.grain(parent,alpha,zindex)
 local zz=zindex or z(parent)
 if true then
  local clip=new('Frame',parent,{Name='Grain',BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=zz,Active=false,Visible=false})
  return clip,new('ImageLabel',clip,{Name='Noise',BackgroundTransparency=1,ImageTransparency=1,Active=false,Visible=false})
 end
 local clip=new('Frame',parent,{Name='Grain',BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ClipsDescendants=true,ZIndex=zz,Active=false})
 local img=new('ImageLabel',clip,{Name='Noise',BackgroundTransparency=1,ScaleType=Enum.ScaleType.Tile,ZIndex=zz,Active=false,
  ImageTransparency=1-(alpha or .2),ResampleMode=Enum.ResamplerMode.Pixelated})
 local src=grainSource()
 local tile=src and SIZE or 32
 if src then img.ImageContent=src else img.Image=FALLBACK end
 img.TileSize=UDim2.fromOffset(tile,tile);img.Size=UDim2.new(1,tile,1,tile)
 img:SetAttribute('GrainTile',tile)
 live[img]=true
 return clip,img
end
-- A solid block filled with grain: the reference's textured bars.
function F.grainBlock(parent,color,alpha,props)
 local b=F.block(parent,color or C.taupe,props)
 F.grain(b,alpha or .45)
 return b
end
local acc=0
RunService.RenderStepped:Connect(function(dt)
 acc+=dt
 if acc<1/24 then return end
 acc=0
 for img in pairs(live) do
  if img.Parent then
   local tile=img:GetAttribute('GrainTile') or SIZE
   img.Position=UDim2.fromOffset(-math.random(0,tile-1),-math.random(0,tile-1))
  end
 end
end)

------------------------------------------------------------------ gradients
-- Gradients (owner, Nov 26: "lets get some gradients going too! ... start
-- adding gradients to the ui everywhere! ui that needs to change can use
-- linear gradients sparingly. however, most gradients should be mesh
-- gradients from either free images or made using online tools. NO FAKE MESH
-- GRADIENTS WITH CIRCLES. ONLY REAL MESH GRADIENTS. this will overhaul the
-- design language of the game").
-- Every surface gradient is a real mesh gradient: an image drawn by SwiftUI's
-- MeshGradient (a grid of colour points joined by Bezier patches, the same
-- construction as Illustrator's gradient mesh) in tools/mesh_gradients.swift,
-- uploaded to Roblox (assets/mesh/ids.json). Each surface shows its own
-- window onto the image, and that window drifts very slowly, so the colour
-- is alive the way the grain is. Linear gradients (F.linear) are only for
-- things that change: bars and the bag filling.
--  paper: cream, peach, blush, lilac (light panels, dark text)
--  dusk: plum, indigo, wine, deep teal (dark panels, light text)
--  ore: the ground's pastel rainbow (the loading screen, rich moments)
--  mint: ready and buy; gold: cash; aurora: weather and night; ember: full, close
F.MESH={
 paper='rbxassetid://138284908337416',dusk='rbxassetid://74788585590391',ore='rbxassetid://125761053573239',
 mint='rbxassetid://87302004314596',gold='rbxassetid://79960975963589',aurora='rbxassetid://123181450573057',
 ember='rbxassetid://121213035511209',
}
-- The flat colour each mesh averages to: a block's own background under the
-- image, so it reads right before the image has loaded.
F.MESH_BASE={
 paper=Color3.fromRGB(248,234,230),dusk=Color3.fromRGB(64,52,86),ore=Color3.fromRGB(214,190,210),
 mint=Color3.fromRGB(150,218,196),gold=Color3.fromRGB(255,196,110),aurora=Color3.fromRGB(70,100,150),
 ember=Color3.fromRGB(240,112,118),
}
-- Text that sits on each.
F.ON_MESH={paper=Color3.fromRGB(78,62,70),dusk=Color3.fromRGB(250,242,240),ore=Color3.fromRGB(70,56,72),
 mint=Color3.fromRGB(30,70,62),gold=Color3.fromRGB(86,52,34),aurora=Color3.fromRGB(246,244,255),ember=Color3.fromRGB(255,246,244)}
local drifting=setmetatable({},{__mode='k'})
local meshSerial=0
-- A mesh gradient filling `parent` (under its children). Returns the
-- ImageLabel. props may set Position/Size (for a padded parent), ZIndex,
-- ImageTransparency; o.still stops the drift.
function F.mesh(parent,name,props,still)
 local id=F.MESH[name] or F.MESH.paper
 meshSerial+=1
 local img=new('ImageLabel',parent,{Name='Mesh',BackgroundTransparency=1,Image=id,Size=UDim2.fromScale(1,1),
  ScaleType=Enum.ScaleType.Crop,ImageRectSize=Vector2.new(340,340),ZIndex=parent:IsA('GuiObject') and parent.ZIndex or 1,Active=false})
 for k,v in pairs(props or {}) do img[k]=v end
 if parent:IsA('GuiObject') and F.MESH_BASE[name] and parent.BackgroundTransparency<1 then parent.BackgroundColor3=F.MESH_BASE[name] end
 -- A window of its own onto the image, drifting on a slow loop.
 local seed=(meshSerial*2.399)%(math.pi*2)
 img.ImageRectOffset=Vector2.new(86+80*math.sin(seed),86+80*math.cos(seed*1.3))
 if not still then drifting[img]=seed end
 img:SetAttribute('Mesh',name)
 return img
end
-- Swap a mesh surface to another palette (a button turning ready).
function F.setMesh(img,name)
 if not img or img:GetAttribute('Mesh')==name then return end
 img.Image=F.MESH[name] or img.Image;img:SetAttribute('Mesh',name)
 local parent=img.Parent
 if parent and parent:IsA('GuiObject') and F.MESH_BASE[name] then parent.BackgroundColor3=F.MESH_BASE[name] end
end
-- A block with a mesh gradient on it.
function F.meshBlock(parent,name,props)
 local b=F.block(parent,F.MESH_BASE[name] or C.bone,props)
 F.mesh(b,name)
 return b
end
-- A linear gradient over a changing element (a bar, the bag): colours left
-- to right (or along `rotation`).
function F.linear(o,colors,rotation)
 local g=o:FindFirstChild('Linear')
 if not g then g=new('UIGradient',o,{Name='Linear'}) end
 local keys={}
 for i,c in ipairs(colors) do keys[i]=ColorSequenceKeypoint.new((i-1)/math.max(1,#colors-1),c) end
 g.Color=ColorSequence.new(keys);g.Rotation=rotation or 0
 return g
end
-- The pastel spectrum the bag and the bars fill with (the ground's hues).
F.SPECTRUM={Color3.fromRGB(255,170,150),Color3.fromRGB(255,206,140),Color3.fromRGB(240,232,150),Color3.fromRGB(160,226,176),
 Color3.fromRGB(140,206,236),Color3.fromRGB(176,170,244),Color3.fromRGB(232,164,224)}
function F.spectrum(t)
 local n=#F.SPECTRUM
 local f=1+math.clamp(t,0,1)*(n-1)
 local i=math.min(n-1,math.floor(f))
 return F.SPECTRUM[i]:Lerp(F.SPECTRUM[i+1],f-i)
end
------------------------------------------------------------------ vivid
-- Vivid (owner, Nov 28: "research fisch, fish it, steal an egg, throw food
-- for animals ... notice how colorful everything is ... there are too many
-- redundant colors and containers. it needs to be more vibrant, and less
-- slop"; docs/LUCK_UI_RESEARCH.md). What the chart games do: no box behind a
-- moment. Words float on the world in a heavy face with a dark outline, each
-- line its own colour meaning one thing; a block is only something you press
-- or a cell that holds something, and then it is one strong colour.
F.INK=Color3.fromRGB(34,24,44) -- the outline under floating words
F.VIVID={
 go=Color3.fromRGB(64,226,120), -- ready, pull, progress
 cash=Color3.fromRGB(255,204,51), -- money
 luck=Color3.fromRGB(255,184,40), -- a lucky roll, guidance
 strain=Color3.fromRGB(255,84,92), -- slipping, full
 sky=Color3.fromRGB(76,182,255),
 white=Color3.new(1,1,1),
}
-- The outline under a floating word (square joins: the language is square).
function F.outline(o,thick,color)
 local s=o:FindFirstChild('Ink') or new('UIStroke',o,{Name='Ink'})
 s.Color=color or F.INK;s.Thickness=thick or 2;s.LineJoinMode=Enum.LineJoinMode.Miter
 s.ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual
 return s
end
-- A floating word: heavy, centred, outlined, no box.
function F.label(parent,text,size,color,props)
 size=size or 20
 local t=new('TextLabel',parent,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text=text or '',TextSize=size,FontFace=F.HEAVY,
  TextColor3=color or C.white,TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center,ZIndex=z(parent)})
 for k,v in pairs(props or {}) do t[k]=v end
 F.outline(t,math.max(2,math.floor(size/11+.5)))
 return t
end
local rainbows=setmetatable({},{__mode='k'})
-- A big word lit from above: white at the top into `color` (a linear
-- gradient on words that come and go).
function F.shine(label,color)
 local g=label:FindFirstChild('Shine') or new('UIGradient',label,{Name='Shine'})
 rainbows[g]=nil;g.Rotation=90;g.Enabled=true
 g.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.new(1,1,1):Lerp(color,.2)),ColorSequenceKeypoint.new(.45,color:Lerp(Color3.new(1,1,1),.12)),
  ColorSequenceKeypoint.new(1,color)})
 return g
end
-- The rarest words run a rainbow that turns slowly.
F.RAINBOW=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(255,92,120)),ColorSequenceKeypoint.new(.2,Color3.fromRGB(255,190,64)),
 ColorSequenceKeypoint.new(.4,Color3.fromRGB(250,246,96)),ColorSequenceKeypoint.new(.6,Color3.fromRGB(96,236,140)),
 ColorSequenceKeypoint.new(.8,Color3.fromRGB(96,170,255)),ColorSequenceKeypoint.new(1,Color3.fromRGB(206,112,255))})
function F.rainbow(label,on)
 local g=label:FindFirstChild('Shine') or new('UIGradient',label,{Name='Shine'})
 if on==false then rainbows[g]=nil;return g end
 g.Color=F.RAINBOW;g.Enabled=true;rainbows[g]=true
 return g
end
-- A vivid surface: the paper mesh gradient multiplied into `color`, so a
-- strong colour still has the mesh's soft shifts in it.
function F.vivid(parent,color,still)
 local img=F.mesh(parent,'paper',{ImageColor3=color},still)
 img:SetAttribute('Vivid',true)
 if parent:IsA('GuiObject') then parent.BackgroundColor3=color end
 return img
end
------------------------------------------------------------------ depth
-- Depth (owner, Dec 4: "ui redesign. look at the before and after. the main
-- thing is the texture behind the buttons. make it applicable to the ui. for
-- example the settings button bg has gears ... not every button needs this
-- treatment ... secondary buttons or sections dont have the bg"; of the
-- lines: "they are not a pattern. there are a few and variable width. they
-- are reflections"; "it has a LOT to give it good depth and you need them
-- ALL"; "one of the layeres should be a sort of glow that wraps the inside";
-- then: "make sure that the shines are wider, more subtle and fill more of
-- it. fix the clipping issues, make the patterns more zoomed out and more
-- subtle. figure out how the exemplar captures the 3d look versus ours
-- looking flat ... then apply everywhere").
-- Why the exemplar reads as 3D and the first pass read flat:
--  1. it is lit: its face runs from a light tint of its own colour at the
--     top to a deeper shade at the bottom (ours was even, with a grey film);
--  2. it has a side: a solid darker band of its own hue along the bottom,
--     under a dark step line, like the edge of a slab (ours was a thin grey
--     film over the face);
--  3. its light is coloured: the glow, rim and texture are lighter tints of
--     the face, not white, so nothing turns grey or chalky;
--  4. its texture is a real halftone: diamonds large at the ends shrinking
--     to nothing, not a pattern faded by opacity;
--  5. its words are 3D too: white, a thick ink outline and an ink drop under
--     them (ours were flat words on a flat face);
--  6. the ink outline wraps everything, and nothing hangs outside it to be
--     cut off by a panel (ours stroked outside the button, so a panel that
--     clips lost it at its edges).
-- So a main surface is, bottom to top and all inside its own bounds: its
-- colour (the mesh), shade (deeper at the bottom), light (a tint at the
-- top), its texture, the reflections (a few wide soft streaks cropped to
-- fill it), the inner glow, a tinted rim, the side band, the ink outline.
--  halftone: the ends of a button; gears, cubes: what a screen is about,
--  small, packed and faint, on its title bar
-- Only the main thing wears it: a screen's title bar and the buttons that
-- act, and the keys of the prompts. Small buttons, close, cells, rows and
-- sections stay plain. Still square. Images from tools/ui_patterns.swift
-- (assets/pattern/ids.json).
F.PATTERN={shine='rbxassetid://123263333609602',glow='rbxassetid://127027823749311',halftone='rbxassetid://106964958644509',
 gears='rbxassetid://103349532724993',cubes='rbxassetid://123745295139277'}
F.PATTERN_TILE={gears=72,cubes=72}
local BLACK=Color3.new(0,0,0)
-- One tiled texture filling `parent`. Returns the ImageLabel (nil for an
-- unknown name). props may set ImageTransparency, ImageColor3, TileSize.
function F.pattern(parent,name,props)
 local id=F.PATTERN[name]
 if not id then return nil end
 local tile=F.PATTERN_TILE[name] or 72
 local img=new('ImageLabel',parent,{Name='Pattern',BackgroundTransparency=1,Image=id,Size=UDim2.fromScale(1,1),ScaleType=Enum.ScaleType.Tile,
  TileSize=UDim2.fromOffset(tile,tile),ImageTransparency=.9,ZIndex=parent:IsA('GuiObject') and parent.ZIndex or 1,Active=false})
 for k,v in pairs(props or {}) do img[k]=v end
 return img
end
local function fall(o,top,bottom)
 return new('UIGradient',o,{Rotation=90,Transparency=NumberSequence.new(top,bottom)})
end
-- The whole stack on `parent` (over its mesh, under its words). o: {pattern
-- ('halftone' default, 'gears', 'cubes', false), outline (px, false for
-- none), side (px), tone ('dark' for a dark surface: fainter light), color
-- (the face colour the tints come from; default the parent's), tile and
-- dots (the halftone's size in px and how see-through it is, for a big
-- surface that wants more of it)}. Returns the holder; hide it to lay the
-- surface flat again.
function F.depth(parent,o)
 o=o or {}
 local zz=parent:IsA('GuiObject') and parent.ZIndex or 1
 local dark=o.tone=='dark'
 local old=parent:FindFirstChild('Depth');if old then old:Destroy() end
 local oldInk=parent:FindFirstChild('DepthInk');if oldInk then oldInk:Destroy() end
 local base=o.color or (parent:IsA('GuiObject') and parent.BackgroundColor3) or C.paper
 local tint=base:Lerp(C.white,dark and .35 or .6)
 local w=parent:IsA('GuiObject') and parent.Size.X.Scale==0 and parent.Size.X.Offset or 0
 local h=parent:IsA('GuiObject') and parent.Size.Y.Scale==0 and parent.Size.Y.Offset or 0
 if w<=0 then w=480 end
 if h<=0 then h=48 end
 local hold=new('Frame',parent,{Name='Depth',BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ClipsDescendants=true,ZIndex=zz,Active=false})
 local function layer(name,props)
  local f=new('Frame',hold,{Name=name,BorderSizePixel=0,ZIndex=zz,Active=false})
  for k,v in pairs(props) do f[k]=v end
  return f
 end
 -- 1. Lit from above: deeper toward the bottom, a tint of itself on top.
 fall(layer('Shade',{BackgroundColor3=BLACK,Size=UDim2.fromScale(1,1)}),1,dark and .7 or .78)
 fall(layer('Light',{BackgroundColor3=tint,Size=UDim2.fromScale(1,.55)}),dark and .7 or .35,1)
 -- 2. Texture, in the face's own light tint.
 local name=o.pattern==nil and 'halftone' or o.pattern
 if name=='halftone' then
  local tile=o.tile or math.clamp(math.min(h*2.4,w),80,150)
  local pw=math.min(tile,math.floor(w/2))
  for k,side in ipairs({0,1}) do
   new('ImageLabel',hold,{Name='Halftone',BackgroundTransparency=1,Image=F.PATTERN.halftone,ScaleType=Enum.ScaleType.Tile,
    TileSize=UDim2.fromOffset(tile,tile),AnchorPoint=Vector2.new(side,0),Position=UDim2.fromScale(side,0),Size=UDim2.new(0,pw,1,0),
    Rotation=k==2 and 180 or 0,ImageColor3=tint,ImageTransparency=o.dots or (dark and .75 or .55),ZIndex=zz,Active=false})
  end
 elseif name then
  F.pattern(hold,name,{ZIndex=zz,ImageColor3=tint,ImageTransparency=dark and .86 or .8})
 end
 -- 3. The reflections: cropped to fill the surface, wide and faint.
 new('ImageLabel',hold,{Name='Shine',BackgroundTransparency=1,Image=F.PATTERN.shine,ScaleType=Enum.ScaleType.Crop,Size=UDim2.fromScale(1,1),
  ImageTransparency=dark and .9 or .8,ZIndex=zz,Active=false})
 -- 4. The glow wrapping the inside, in the tint.
 new('ImageLabel',hold,{Name='Glow',BackgroundTransparency=1,Image=F.PATTERN.glow,ScaleType=Enum.ScaleType.Slice,SliceCenter=Rect.new(40,40,88,88),
  SliceScale=math.clamp(h/128,.25,.6),Size=UDim2.fromScale(1,1),ImageColor3=tint,ImageTransparency=dark and .65 or .3,ZIndex=zz,Active=false})
 -- 5. A rim of light along the top edge.
 layer('Rim',{BackgroundColor3=tint,BackgroundTransparency=dark and .55 or .15,Size=UDim2.new(1,0,0,2)})
 -- 6. The side: a solid band of its own colour, deeper, under a step line.
 local side=o.side or math.clamp(math.floor(h*.18+.5),5,14)
 layer('Side',{BackgroundColor3=base:Lerp(BLACK,.4),BackgroundTransparency=.08,AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),
  Size=UDim2.new(1,0,0,side)})
 layer('Step',{BackgroundColor3=base:Lerp(BLACK,.62),AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,0,1,-side),Size=UDim2.new(1,0,0,1)})
 -- 7. The ink outline, inside the bounds so no panel can cut it.
 local ink=o.outline==nil and 3 or o.outline
 if ink then
  layer('InkTop',{BackgroundColor3=F.INK,Size=UDim2.new(1,0,0,ink)})
  layer('InkBottom',{BackgroundColor3=F.INK,AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.new(1,0,0,ink)})
  layer('InkLeft',{BackgroundColor3=F.INK,Size=UDim2.new(0,ink,1,0)})
  layer('InkRight',{BackgroundColor3=F.INK,AnchorPoint=Vector2.new(1,0),Position=UDim2.fromScale(1,0),Size=UDim2.new(0,ink,1,0)})
 end
 return hold
end
-- A screen's title bar (owner, Dec 6: "the main thing needs a bar";
-- "overall MOST main ui in the game needs to have the patterned dot
-- effect"): one strong colour under the whole depth stack, the halftone
-- dots at both its ends. set(color) repaints it (a dark colour takes the
-- fainter light). o: more options for F.depth. Its words: F.barText.
function F.bar(parent,color,props,o)
 local bar=new('Frame',parent,{Name='Bar',BackgroundColor3=color,ZIndex=z(parent),ClipsDescendants=true})
 for k,v in pairs(props or {}) do bar[k]=v end
 local face=F.vivid(bar,color,true)
 local self={root=bar,face=face}
 function self.set(c)
  if self.color==c then return end
  self.color=c
  bar.BackgroundColor3=c;face.ImageColor3=c
  local opt={color=c,outline=4,tone=(c.R*.3+c.G*.59+c.B*.11)<.3 and 'dark' or nil}
  for k,v in pairs(o or {}) do opt[k]=v end
  self.depth=F.depth(bar,opt)
 end
 self.set(color)
 return self
end
-- Words on a bar: heavy and white with the ink outline and the drop.
function F.barText(bar,text,size,props)
 local t=F.label(bar,text,size,C.white,{ZIndex=bar.ZIndex+3,TextXAlignment=Enum.TextXAlignment.Left})
 local color=nil
 for k,v in pairs(props or {}) do if k=='TextColor3' then color=v else t[k]=v end end
 F.depthText(t,nil,color)
 return t
end
-- 3D words: white, an ink outline, and an ink copy dropped under them. The
-- drop follows the word's text, size, font, place and visibility. on=false
-- takes it off again (the word keeps the colour it is given).
function F.depthText(label,on,color)
 local drop=label.Parent and label.Parent:FindFirstChild((label.Name)..'Drop')
 if on==false then
  if drop then drop.Visible=false end
  local s=label:FindFirstChild('Ink');if s then s.Enabled=false end
  return
 end
 local px=math.max(2,math.floor(label.TextSize/9+.5))
 local s=F.outline(label,math.max(2,math.floor(label.TextSize/10+.5)));s.Enabled=true
 label.TextColor3=color or C.white
 if not drop then
  drop=label:Clone()
  for _,c in ipairs(drop:GetChildren()) do if not c:IsA('UIStroke') then c:Destroy() end end
  drop.Name=label.Name..'Drop';drop.ZIndex=math.max(1,label.ZIndex-1);drop.TextColor3=F.INK
  drop.Parent=label.Parent
  for _,prop in ipairs({'Text','TextSize','FontFace','Visible','TextXAlignment','TextYAlignment','TextTransparency','Size','AnchorPoint'}) do
   label:GetPropertyChangedSignal(prop):Connect(function() drop[prop]=label[prop] end)
  end
  local function place() drop.Position=label.Position+UDim2.fromOffset(0,px) end
  label:GetPropertyChangedSignal('Position'):Connect(place);place()
  label.Destroying:Connect(function() drop:Destroy() end)
 end
 drop.Visible=label.Visible
 local ds=drop:FindFirstChild('Ink');if ds then ds.Enabled=true;ds.Thickness=s.Thickness end
 return drop
end
F.shownPrompts={}
local driftAcc=0
RunService.RenderStepped:Connect(function(dt)
 driftAcc+=dt
 if driftAcc<1/30 then return end
 local t=os.clock()
 driftAcc=0
 for img,seed in pairs(drifting) do
  if img.Parent then
   img.ImageRectOffset=Vector2.new(86+80*math.sin(t*.045+seed),86+80*math.cos(t*.037+seed*1.3))
  end
 end
 for g in pairs(rainbows) do
  if g.Parent then g.Rotation=(t*90)%360 end
 end
 -- (Dec 6: a prompt's key and word showed through an open shop's veil, "E
 -- Shop" over the Advanced Shop's own BUY. F.promptsHidden, set by the
 -- client, is true while a screen is up; the keys are not drawn then.)
 local hide=F.promptsHidden~=nil and F.promptsHidden()==true
 for _,g in pairs(F.shownPrompts) do if g.Enabled==hide then g.Enabled=not hide end end
end)

------------------------------------------------------------------ pieces
-- Strip the old kit's decoration (rounding, outlines, gradients, studs,
-- rims, gloss) from an existing object.
function F.flatten(o)
 for _,c in ipairs(o:GetChildren()) do
  if c:IsA('UICorner') or c:IsA('UIStroke') or c:IsA('UIGradient') or c.Name=='StudSurface' or c.Name=='KitRim' or c.Name=='KitGloss' then c:Destroy() end
 end
 if o:IsA('GuiObject') then o.BorderSizePixel=0 end
 return o
end
-- A flat button. o: {text, size(px), color, textColor, onClick, font}.
-- Hover lifts a layer of grain over it; press darkens it.
function F.button(parent,o)
 o=o or {}
 local color=o.color or C.soot
 local b=new('TextButton',parent,{Text='',AutoButtonColor=false,BackgroundColor3=color,Size=o.size or UDim2.fromOffset(64,32),
  Position=o.pos or UDim2.new(),ZIndex=z(parent),Selectable=true})
 local label=F.text(b,o.text or '',o.textSize or 14,o.textColor or C.bone,{FontFace=o.font or F.MONO_BOLD,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=b.ZIndex+2})
 local _,noise=F.grain(b,0,b.ZIndex+1)
 -- Pointed at: a pale wash over the face.
 local wash=new('Frame',b,{Name='Hover',Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,ZIndex=b.ZIndex+1,Active=false})
 -- (o.mesh: the face is a mesh gradient while enabled; disabled it is flat.)
 local face=o.mesh and F.mesh(b,o.mesh,{ZIndex=b.ZIndex}) or nil
 -- (Dec 4: a main button wears the whole depth stack over its mesh (see
 -- depth) and 3D words while it can be pressed. Main is a mesh button larger
 -- than 48 px square; o.depth=false leaves one plain, o.depth=true forces
 -- it, o.pattern picks another texture. Disabled, it lies flat and its words
 -- take the colour the caller gives, such as red for a price out of reach.)
 local sz=b.Size
 local main=sz.X.Scale>0 or sz.Y.Scale>0 or sz.X.Offset*sz.Y.Offset>2304
 local lines=face and o.depth~=false and (o.depth or main) and F.depth(b,{pattern=o.pattern,color=F.MESH_BASE[o.mesh]}) or nil
 local self={root=b,label=label,noise=noise,color=color,enabled=true,face=face,mesh=o.mesh,lines=lines,textColor=label.TextColor3}
 local hovering=false
 local function paint()
  b.BackgroundColor3=self.color
  if lines then
   lines.Visible=self.enabled
   if self.enabled and label.Text~='' then F.depthText(label) else F.depthText(label,false);label.TextColor3=self.textColor end
  end
  if face then face.Visible=self.enabled;if self.enabled then b.BackgroundColor3=F.MESH_BASE[self.mesh] or self.color end end
  wash.BackgroundTransparency=(hovering and self.enabled) and .8 or 1
 end
 self.paint=paint
 b.MouseEnter:Connect(function() hovering=true;paint() end)
 b.MouseLeave:Connect(function() hovering=false;paint() end)
 b.SelectionGained:Connect(function() hovering=true;paint() end)
 b.SelectionLost:Connect(function() hovering=false;paint() end)
 b.MouseButton1Down:Connect(function() if self.enabled then b.BackgroundColor3=self.color:Lerp(C.coal,.35) end end)
 b.MouseButton1Up:Connect(paint)
 b.Activated:Connect(function() paint();if o.onClick then o.onClick(self) end end)
 function self.set(text,col,textColor,enabled,mesh)
  if text then label.Text=text end
  if col then self.color=col end
  if textColor then label.TextColor3=textColor;self.textColor=textColor end
  if enabled~=nil then self.enabled=enabled end
  if mesh and face then self.mesh=mesh;F.setMesh(face,mesh);if lines then lines=F.depth(b,{pattern=o.pattern,color=F.MESH_BASE[mesh]});self.lines=lines end end
  paint()
 end
 paint()
 return self
end
-- ×: two thin bars crossed, no glyph.
-- Drone cores (owner, Dec 3: "eventually drones themselves will be combined
-- to make merged drone cores (make the cores spheres) so the ui to represent
-- how many drones you have is circles. so each circle is a color. you start
-- out with white circles with black outlines"). The one round thing in this
-- language, because a core is a sphere: a row of circles, white with an ink
-- rim. set(n, size, maxWidth, lit, colors): n circles `size` across, closing
-- up over one another when they would run past maxWidth; the first `lit`
-- are whole and the rest hollow (cores you still need); colors[i] is core
-- i's colour once merged cores exist. Returns the row's width.
F.CORE_INK=Color3.fromRGB(24,22,28)
function F.cores(parent,props)
 local holder=new('Frame',parent,{Name='Cores',BackgroundTransparency=1,Size=UDim2.fromOffset(0,16),ZIndex=z(parent),Active=false})
 for k,v in pairs(props or {}) do holder[k]=v end
 local self={root=holder,dots={},width=0}
 function self.set(n,size,maxWidth,lit,colors)
  n=math.clamp(math.floor(tonumber(n) or 0),0,64);size=size or 14
  lit=lit or n
  local step=size+3
  if n>1 and maxWidth and (n-1)*step+size>maxWidth then step=math.max(3,(maxWidth-size)/(n-1)) end
  for i=1,n do
   local d=self.dots[i]
   if not d then
    d=new('Frame',holder,{Name='Core',AnchorPoint=Vector2.new(0,.5),BackgroundColor3=C.white,ZIndex=holder.ZIndex+1,Active=false,LayoutOrder=i})
    new('UICorner',d,{CornerRadius=UDim.new(1,0)})
    new('UIStroke',d,{Name='Rim',Color=F.CORE_INK,Thickness=2})
    self.dots[i]=d
   end
   local whole=i<=lit
   d.Visible=true;d.Size=UDim2.fromOffset(size,size);d.Position=UDim2.new(0,math.floor((i-1)*step+.5),.5,0)
   d.BackgroundColor3=colors and colors[i] or C.white
   d.BackgroundTransparency=whole and 0 or .8
   d.Rim.Transparency=whole and 0 or .35
  end
  for i=n+1,#self.dots do self.dots[i].Visible=false end
  self.width=n>0 and math.floor((n-1)*step+size+.5) or 0
  holder.Size=UDim2.new(0,self.width,holder.Size.Y.Scale,holder.Size.Y.Offset)
  return self.width
 end
 return self
end
function F.cross(parent,color,thick)
 local holder=new('Frame',parent,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.42,.42),ZIndex=z(parent,2)})
 for _,r in ipairs({45,-45}) do
  new('Frame',holder,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1.35,0,0,thick or 2),Rotation=r,BackgroundColor3=color or C.bone,ZIndex=holder.ZIndex})
 end
 return holder
end
-- A row of n squares (levels, slots). Returns the squares.
function F.squares(parent,n,size,gap,color)
 local out={}
 for i=1,n do
  out[i]=new('Frame',parent,{Position=UDim2.fromOffset((i-1)*(size+gap),0),Size=UDim2.fromOffset(size,size),BackgroundColor3=color or C.stone,ZIndex=z(parent)})
 end
 return out
end
-- Sound on/off without an icon: three bars that stand when sound is on and
-- lie flat when it is off.
function F.soundMark(parent,color)
 local holder=new('Frame',parent,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(16,14),ZIndex=z(parent,2)})
 local bars={}
 for i,h in ipairs({.55,1,.75}) do
  bars[i]=new('Frame',holder,{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,(i-1)*6,1,0),Size=UDim2.new(0,4,h,0),BackgroundColor3=color or C.soot,ZIndex=holder.ZIndex})
 end
 local heights={.55,1,.75}
 local strike=new('Frame',holder,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(24,3),Rotation=-40,BackgroundColor3=color or C.soot,ZIndex=holder.ZIndex+1,Visible=false})
 return function(on)
  -- (Off was one flat dash, which read as "minimise"; Dec 1.) Off: the
  -- bars stay, dimmed, with one line struck across them.
  for i,b in ipairs(bars) do
   b.Visible=true
   b.Size=UDim2.new(0,4,heights[i],0)
   b.BackgroundTransparency=on and 0 or .6
  end
  strike.Visible=not on
 end
end
-- Roblox's own prompt card (key, action, object name, rounded dark panel)
-- becomes a key square and one word. Prompts that already draw their own
-- look (Style Custom: the gem tether, the pack counter) are left alone.
function F.prompts(player)
 local PPS=game:GetService('ProximityPromptService')
 local function adopt(p)
  if p:IsA('ProximityPrompt') and p.Style==Enum.ProximityPromptStyle.Default then
   p.Style=Enum.ProximityPromptStyle.Custom;p:SetAttribute('FlatPrompt',true)
  end
  -- (A prompt not meant for you, such as tucking in your own drone: off here only.)
  if p:IsA('ProximityPrompt') and p:GetAttribute('HideFor')==player.UserId then p.Enabled=false end
 end
 for _,d in ipairs(workspace:GetDescendants()) do adopt(d) end
 workspace.DescendantAdded:Connect(adopt)
 local shown=F.shownPrompts
 PPS.PromptShown:Connect(function(p,input)
  if not p:GetAttribute('FlatPrompt') or shown[p] then return end
  local anchor=p.Parent
  if not anchor or not (anchor:IsA('BasePart') or anchor:IsA('Attachment')) then return end
  local word=string.upper(p.ActionText~='' and p.ActionText or 'USE')
  local touch=input==Enum.ProximityPromptInputType.Touch
  local key=input==Enum.ProximityPromptInputType.Gamepad and ((p.GamepadKeyCode.Name:gsub('^Button','')))
   or (p.KeyboardKeyCode.Name)
  word=word:sub(1,1)..word:sub(2):lower()
  -- (Nov 28, vivid: no dusk block. A green key square and the word floating
  -- beside it, outlined; on touch the word sits on the green, to tap.)
  local w=(touch and 0 or 40)+12+#word*11+12
  local gui=new('BillboardGui',player:FindFirstChildOfClass('PlayerGui'),{Name='FlatPrompt',Adornee=anchor,AlwaysOnTop=true,LightInfluence=0,
   Size=UDim2.fromOffset(w,40),StudsOffsetWorldSpace=Vector3.new(0,2.4,0),ResetOnSpawn=false,Active=true,ClipsDescendants=false})
  local b=new('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text='',AutoButtonColor=false})
  local face=touch and b or new('Frame',b,{Name='Key',Size=UDim2.fromOffset(40,40),ZIndex=b.ZIndex+1})
  if touch then b.BackgroundTransparency=0 end
  F.vivid(face,F.VIVID.go,true)
  F.depth(face,{outline=2}) -- (Dec 4: the key is the main thing.)
  if not touch then F.depthText(F.label(face,key,20,C.white,{ZIndex=face.ZIndex+3})) end
  F.label(b,word,20,C.white,{TextXAlignment=Enum.TextXAlignment.Left,Position=UDim2.fromOffset(touch and 12 or 50,0),
   Size=UDim2.new(1,touch and -24 or -50,1,0),ZIndex=b.ZIndex+3})
  if p.HoldDuration>0 then
   -- A hold prompt (the teleport pads): the press is held, and a white bar
   -- fills along the bottom while it is.
   b.MouseButton1Down:Connect(function() p:InputHoldBegin() end)
   b.MouseButton1Up:Connect(function() p:InputHoldEnd() end)
   b.MouseLeave:Connect(function() p:InputHoldEnd() end)
   local bar=new('Frame',b,{Name='Hold',BackgroundColor3=C.white,BorderSizePixel=0,AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,0,1,6),Size=UDim2.new(0,0,0,4),ZIndex=b.ZIndex+4})
   local tween=nil
   local TS=game:GetService('TweenService')
   local began=p.PromptButtonHoldBegan:Connect(function()
    if tween then tween:Cancel() end
    bar.Size=UDim2.new(0,0,0,4)
    tween=TS:Create(bar,TweenInfo.new(p.HoldDuration,Enum.EasingStyle.Linear),{Size=UDim2.new(1,0,0,4)});tween:Play()
   end)
   local ended=p.PromptButtonHoldEnded:Connect(function()
    if tween then tween:Cancel() end
    tween=TS:Create(bar,TweenInfo.new(.15),{Size=UDim2.new(0,0,0,4)});tween:Play()
   end)
   gui.Destroying:Connect(function() began:Disconnect();ended:Disconnect() end)
  else
   b.Activated:Connect(function() p:InputHoldBegin();task.defer(function() p:InputHoldEnd() end) end)
  end
  shown[p]=gui
 end)
 PPS.PromptHidden:Connect(function(p) local g=shown[p];shown[p]=nil;if g then g:Destroy() end end)
 PPS.PromptTriggered:Connect(function(p)
  local g=shown[p];if not g then return end
  -- The key goes down: a dark flash.
  local b=g:FindFirstChildOfClass('TextButton');local face=b and (b:FindFirstChild('Key') or b)
  if face then
   face.BackgroundColor3=F.VIVID.go:Lerp(C.coal,.45)
   local img=face:FindFirstChild('Mesh');if img then img.ImageColor3=face.BackgroundColor3 end
   task.delay(.12,function()
    if face.Parent then face.BackgroundColor3=F.VIVID.go;if img then img.ImageColor3=F.VIVID.go end end
   end)
  end
 end)
end
function F.money(n)
 n=math.floor(tonumber(n) or 0)
 if n>=1e9 then return (string.format('$%.1fB',n/1e9):gsub('%.0B','B')) end
 if n>=1e6 then return (string.format('$%.1fM',n/1e6):gsub('%.0M','M')) end
 if n>=1e5 then return (string.format('$%.0fK',n/1e3)) end
 local r=(tostring(n):reverse():gsub('(%d%d%d)','%1,'):reverse():gsub('^,',''));return '$'..r
end
return F
