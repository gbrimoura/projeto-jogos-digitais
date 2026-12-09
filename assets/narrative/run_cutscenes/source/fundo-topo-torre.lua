-- Pixel-art cutscene backdrop; Modern Pixel, 576x324, opaque.
-- Locked 22-color palette: project industrial steel/copper plus a restrained dieselpunk dusk ramp.
local out=assert(app.params.out)
local pc=app.pixelColor
local hex={
  black=0x10131C, ink=0x141A24, navy=0x18212C, dark=0x1C2935,
  plate=0x243340, edge=0x344654, dusty=0x405261, iron=0x2B3037,
  copper=0x594037, brass=0x7A5A41, gold=0xB18751, darkgold=0x463831,
  glass=0x1C3540, lowshine=0x233D47,
  duskHigh=0x2B2B46, dusk=0x3B3558, mauve=0x52415F,
  rose=0x774857, ember=0xAA5654, sunset=0xD27752,
  apricot=0xE8A35C, paleGold=0xF6C477,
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
  R('black',x,y,3,3); R('gold',x+1,y+1,1,1)
end

-- Office walls frame a large panoramic window; discrete bands keep the dusk pixelated.
R('ink',0,0,W,H); R('black',0,0,W,8); R('dark',0,8,W,5)
for y=20,206,46 do
  R('black',0,y,W,2); R('navy',0,y+2,W,1)
  for x=22,554,66 do P(x,y+7,58,34,'dark','black','edge') end
end
P(24,20,528,190,'plate','black','brass')
R('black',32,28,512,174)
-- Sky bands visible through the glass.
R('duskHigh',35,31,506,31); R('dusk',35,62,506,27)
R('mauve',35,89,506,24); R('rose',35,113,506,20)
R('ember',35,133,506,16); R('sunset',35,149,506,13)
R('apricot',35,162,506,8); R('paleGold',35,170,506,3)
R('lowshine',35,31,506,2); R('glass',35,31,2,142)

-- Layered city silhouettes with stepped roofs, smokestacks, and small warm windows.
local city={
  {x=38,y=129,w=49,h=41,c='duskHigh'}, {x=91,y=111,w=38,h=59,c='navy'},
  {x=132,y=126,w=56,h=44,c='duskHigh'}, {x=193,y=101,w=42,h=69,c='navy'},
  {x=240,y=120,w=40,h=50,c='duskHigh'}, {x=285,y=94,w=54,h=76,c='navy'},
  {x=345,y=116,w=42,h=54,c='duskHigh'}, {x=391,y=105,w=52,h=65,c='navy'},
  {x=448,y=126,w=39,h=44,c='duskHigh'}, {x=492,y=112,w=46,h=58,c='navy'},
}
for _,b in ipairs(city) do
  R(b.c,b.x,b.y,b.w,b.h)
  R('black',b.x,b.y,b.w,2)
  R('edge',b.x+4,b.y+5,2,math.min(12,b.h-5))
end
R('black',202,89,5,22); R('edge',203,84,3,8); R('black',300,84,7,14)
R('brass',300,78,7,5); R('black',416,94,4,12)
for _,w in ipairs({
  {47,142},{58,153},{104,124},{115,140},{145,138},{164,151},{203,117},{219,134},
  {253,139},{296,111},{315,126},{354,133},{373,147},{402,117},{427,136},{459,142},
  {503,126},{521,145},
}) do R('apricot',w[1],w[2],3,4) end
for _,w in ipairs({{77,159},{126,152},{177,135},{232,155},{270,151},{336,148},{389,132},{442,154},{482,157},{531,139}}) do
  R('gold',w[1],w[2],2,3)
end

-- Heavy mullions and a copper sill, matching the tower's industrial interior.
R('black',151,28,7,174); R('edge',153,29,2,171); R('brass',157,29,1,171)
R('black',278,28,7,174); R('edge',280,29,2,171); R('brass',284,29,1,171)
R('black',404,28,7,174); R('edge',406,29,2,171); R('brass',410,29,1,171)
R('black',32,100,512,5); R('edge',34,101,508,1)
R('black',28,199,520,13); R('copper',31,200,514,3); R('gold',34,201,508,1)
for x=44,548,28 do bolt(x,204) end

-- A quiet office floor and compact desk silhouette, leaving actor feet readable.
R('black',0,216,W,4); R('brass',0,220,W,2); R('dark',0,222,W,4)
P(39,184,188,30,'iron','black','edge')
R('brass',47,187,172,2); R('black',52,195,162,7)
R('black',57,214,8,13); R('iron',58,214,4,13); R('black',201,214,8,13); R('iron',202,214,4,13)
P(436,70,84,49,'dark','black','brass')
R('black',443,78,70,34); R('brass',447,82,62,3); R('lowshine',447,88,62,2)
for x=452,500,16 do R('black',x,96,7,8); R('edge',x+1,97,4,6) end

R('black',0,247,W,2); R('iron',0,249,W,2); R('ink',0,251,W,73)
for y=268,323,18 do R('navy',0,y,W,1) end
for x=18,558,54 do R('dark',x,253,1,71) end
for x=12,560,30 do bolt(x,226) end

assert(image:saveAs(out .. '/fundo-topo-torre.png'))
