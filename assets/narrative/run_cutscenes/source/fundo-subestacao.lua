-- Pixel-art cutscene backdrop; Modern Pixel, 576x324, opaque.
-- Palette: 17 locked steel/amber colors from subestacao-opus.lua and existing floor-2 art,
-- plus four deliberate cyan light colors requested for the relay room.
local out=assert(app.params.out)
local pc=app.pixelColor
local hex={
  black=0x0D1016, ink=0x12161C, shadow=0x141921, navy=0x181D25,
  steelDark=0x1E2430, steel=0x242C38, plate=0x272F3B, edge=0x2C383E,
  edgeLight=0x34404E, metal=0x363C46, iron=0x46423A, ceramic=0x726F63,
  amberDark=0x604822, amber=0x967438, amberLight=0xC0A05A,
  cyanDark=0x174451, cyan=0x276C78, cyanLight=0x61CFD0, glow=0xA6F2DB,
  smoke=0x2C3440, rivet=0x545B61,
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
local function P(x,y,w,h,fill,edge,hi)
  R(edge,x,y,w,h); R(fill,x+2,y+2,w-4,h-4); R(hi,x+3,y+3,w-6,1)
end
local function bolt(x,y)
  R('black',x,y,3,3); R('rivet',x+1,y+1,1,1)
end
local function insulator(x,y,scale)
  local w=10*scale
  R('black',x-1,y,w+2,38*scale)
  for s=0,4 do
    local yy=y+s*7*scale
    local pad= (s%2==0) and 0 or scale
    R(s%2==0 and 'ceramic' or 'iron',x-pad,yy,w+pad*2,6*scale)
    R(s%2==0 and 'edgeLight' or 'smoke',x,yy,w,1)
    if scale>1 then R('steelDark',x+2,yy+4*scale,w-4,1) end
  end
  R('amberDark',x+3*scale,y+35*scale,4*scale,4*scale)
end

-- Wall, large plate rhythm, and an intentionally quiet lower floor.
R('navy',0,0,W,H)
R('black',0,0,W,7); R('steelDark',0,7,W,3)
for row=0,4 do
  local y=18+row*42
  local offset=(row%2)*26
  for x=-offset,575,58 do
    P(x+2,y,54,36,row%2==0 and 'steel' or 'plate','black','edge')
    bolt(x+6,y+5); bolt(x+48,y+5)
  end
end

-- Thick overhead bus bars, interrupted by ceramic hangers.
R('black',0,26,W,16); R('metal',0,29,W,9); R('edgeLight',0,30,W,2); R('steelDark',0,37,W,3)
R('black',0,51,W,11); R('amberDark',0,54,W,3); R('amber',0,55,W,2)
R('black',0,59,W,9); R('smoke',0,61,W,5); R('cyanDark',0,62,W,1)
for x=46,526,80 do
  insulator(x,8,1)
  R('black',x+2,47,6,20); R('ceramic',x+3,48,3,9); R('amber',x+3,59,3,3)
end

-- Control cabinet and relay rack, following the existing second-floor shapes.
P(34,78,168,117,'steelDark','black','edge')
P(42,87,152,100,'edge','black','steel')
R('black',47,94,142,79); R('steelDark',49,96,138,75)
for x=55,180,9 do R('steel',x,100,5,66); R('edgeLight',x,101,1,63) end
P(70,114,92,25,'amberDark','black','amber')
R('amberLight',76,117,80,3); R('amber',76,124,48,2)
for x=79,145,16 do R('black',x,145,7,16); R('cyanDark',x+2,147,3,11); R('cyan',x+2,148,1,5) end
for x=45,187,47 do bolt(x,82); bolt(x,190) end
R('black',34,198,167,6); R('edgeLight',37,199,161,2)

P(359,77,179,126,'steelDark','black','edge')
R('black',368,86,161,106); R('navy',371,89,155,100)
for row=0,2 do
  local y=94+row*32
  R('black',368,y+25,161,6); R('edgeLight',372,y+26,153,2)
  for col=0,5 do
    local x=379+col*24
    insulator(x,y,1)
    R(col%2==0 and 'amber' or 'cyan',x+3,y+39,4,3)
    if col%2==1 then R('cyanLight',x+4,y+39,2,1) end
  end
end
for x=374,518,48 do bolt(x,81); bolt(x,196) end

-- Floor-level relay plinths with restrained status lamps.
for _,x in ipairs({218,276,334}) do
  P(x,166,42,44,'steelDark','black','edge')
  R('black',x+6,175,30,24); R('edge',x+8,177,26,18)
  R('amber',x+11,182,6,3); R('cyanDark',x+23,182,6,3); R('cyanLight',x+24,183,3,1)
  for bx=x+8,x+33,8 do R('steelDark',bx,190,4,2) end
end

-- Actor floor at y=221; below it, only dim steel seams remain behind dialogue.
R('black',0,218,W,4); R('amberDark',0,222,W,2); R('steelDark',0,224,W,3)
R('black',0,247,W,2); R('metal',0,249,W,2); R('black',0,251,W,73)
for y=267,323,18 do R('steelDark',0,y,W,1) end
for x=18,558,46 do R('navy',x,253,1,71) end
for x=12,560,30 do bolt(x,226) end

assert(image:saveAs(out .. '/fundo-subestacao.png'))
