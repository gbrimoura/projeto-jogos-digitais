-- Pixel-art cutscene backdrop; Modern Pixel, 576x324, opaque.
-- Locked 18-color palette copied from draw_pressure_hall.lua.
local out=assert(app.params.out)
local pc=app.pixelColor
local hex={
  black=0x10131C, ink=0x141A24, navy=0x18212C, dark=0x1C2935,
  plate=0x243340, edge=0x344654, dusty=0x405261, iron=0x2B3037,
  copper=0x594037, brass=0x7A5A41, light=0xB18751, darkgold=0x463831,
  glass=0x1C3540, glassDark=0x162C37, shine=0x2B4750, lowshine=0x233D47,
  warning=0xA36145, rivet=0x5A6064,
}
local p={}
for k,c in pairs(hex) do p[k]=pc.rgba((c>>16)&255,(c>>8)&255,c&255,255) end
local W,H=576,324
local image=Image(W,H,ColorMode.RGB)
local function R(c,x,y,w,h)
  for py=math.max(0,y),math.min(H-1,y+h-1) do
    for px=math.max(0,x),math.min(W-1,x+w-1) do image:drawPixel(px,py,p[c]) end
  end
end
local function D(c,x,y,r)
  for dy=-r,r do
    local dx=math.floor(math.sqrt(r*r-dy*dy))
    R(c,x-dx,y+dy,dx*2+1,1)
  end
end
local function P(x,y,w,h,fill,edge,hi)
  R(edge,x,y,w,h); R(fill,x+2,y+2,w-4,h-4); R(hi,x+3,y+3,w-6,1)
end
local function bolt(x,y)
  R('black',x,y,3,3); R('rivet',x+1,y+1,1,1)
end
local function pipe_x(x,y,w)
  R('black',x,y,w,11); R('iron',x,y+2,w,7); R('brass',x,y+2,w,2); R('copper',x,y+8,w,2)
  for bx=x+8,x+w-8,32 do bolt(bx,y+4) end
end
local function pipe_y(x,y,h)
  R('black',x,y,12,h); R('iron',x+2,y,8,h); R('brass',x+3,y,2,h); R('copper',x+8,y,2,h)
  for by=y+16,y+h-12,42 do R('black',x-3,by,18,8); R('rivet',x-1,by+1,14,2) end
end

-- Broad steel planes keep the stage readable behind the cast.
R('ink',0,0,W,H)
R('black',0,0,W,7); R('dark',0,7,W,4)
for row=0,4 do
  local y=20+row*42
  R('black',0,y,W,2); R('navy',0,y+2,W,1)
  local offset=(row%2)*31
  for x=-offset,575,62 do
    P(x+3,y+6,57,31,row%2==0 and 'dark' or 'plate','black','edge')
    bolt(x+7,y+10); bolt(x+52,y+10)
  end
end

-- Recessed inspection windows, echoing the Supervisor arena.
for _,x in ipairs({36,411}) do
  P(x,45,129,111,'glassDark','black','edge')
  R('glass',x+7,53,115,75); R('lowshine',x+9,56,111,2)
  for pane=0,2 do
    local px=x+9+pane*37
    R('shine',px,58,2,65); R('black',px+33,58,2,69)
    R('navy',px+4,103+(pane%2)*5,24,24)
    R('plate',px+8,113,13,14)
    R('lowshine',px+4,62,27,2)
  end
  R('black',x+5,132,119,5); R('copper',x+8,139,113,2)
  bolt(x+2,48); bolt(x+119,48)
end

-- Central pressure gauge with an amber needle and chunky ticks.
P(222,32,132,151,'navy','black','edge')
R('iron',231,43,114,5); R('brass',235,44,106,2)
D('black',288,105,48); D('iron',288,105,44); D('darkgold',288,105,41); D('glassDark',288,105,37)
for tick=0,11 do
  local a=(0.72+tick*0.143)*math.pi
  local tx=288+math.floor(math.cos(a)*32+0.5)
  local ty=105+math.floor(math.sin(a)*32+0.5)
  R(tick>8 and 'warning' or 'light',tx-1,ty-1,3,3)
end
R('black',285,75,6,31); R('warning',287,79,2,25); R('black',280,102,17,6); R('light',286,103,4,3)
for _,y in ipairs({158,171}) do R('black',238,y,100,3); R('edge',241,y+1,94,1) end
bolt(230,47); bolt(340,47); bolt(230,169); bolt(340,169)

-- Copper supply pipes and steam vents on the outer walls.
pipe_x(0,22,576); pipe_x(0,188,576)
pipe_y(15,0,218); pipe_y(549,0,218)
for _,x in ipairs({72,181,383,494}) do
  R('black',x,171,22,43); R('iron',x+3,174,16,37); R('brass',x+5,175,3,34)
  R('darkgold',x-5,184,32,5); bolt(x+8,178)
end
for _,s in ipairs({{67,181,18},{102,178,12},{470,180,17},{506,176,11}}) do
  D('glassDark',s[1],s[2],s[3]); D('shine',s[1]-2,s[2]-3,s[3]-4)
  R('glassDark',s[1]-s[3]-2,s[2]-1,s[3]*2+4,8)
end

-- Quiet actor floor and low-contrast foreground beneath the dialogue panel.
R('black',0,218,W,4); R('copper',0,222,W,2); R('dark',0,224,W,3)
for x=8,568,48 do R('black',x,225,1,23) end
R('black',0,247,W,2); R('iron',0,249,W,3); R('ink',0,252,W,72)
for y=267,323,18 do R('navy',0,y,W,1) end
for x=22,555,78 do R('dark',x,260,1,64) end
for x=12,560,28 do bolt(x,226) end

assert(image:saveAs(out .. '/fundo-caldeira.png'))
