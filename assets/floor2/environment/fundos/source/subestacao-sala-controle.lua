local W,H=576,324
local spr=Sprite(W,H,ColorMode.RGB)
local function C(r,g,b) return app.pixelColor.rgba(r,g,b,255) end
local img
local function R(x,y,w,h,c)
  for j=math.max(0,y),math.min(H-1,y+h-1) do
    for i=math.max(0,x),math.min(W-1,x+w-1) do img:drawPixel(i,j,c) end
  end
end
local function O(x,y,w,h,c) R(x+1,y,w-2,1,c) R(x+1,y+h-1,w-2,1,c) R(x,y+1,1,h-2,c) R(x+w-1,y+1,1,h-2,c) end
local function B(x,y,w,h,f,o) R(x+1,y+1,w-2,h-2,f) O(x,y,w,h,o) end
local function paint(layer,name,fn)
  layer.name=name img=Image(W,H,ColorMode.RGB) fn()
  spr:newCel(layer,spr.frames[1],img,Point(0,0)) return layer
end

paint(spr.layers[1],"Wall Base",function()
  for y=0,215 do local k=y//27 R(0,y,W,1,C(30-k,36-k,48-k)) end
  R(0,216,W,108,C(13,16,22))
end)
paint(spr:newLayer(),"Steel Panels",function()
  R(0,8,W,10,C(44,52,64)) O(0,8,W,10,C(20,24,32))
  for row=0,3 do
    local y,off=24+row*46,(row%2)*32
    for x=-off,W,64 do
      B(x+2,y,60,42,C(36+row,44+row,56+row),C(20,25,33))
      R(x+4,y+2,56,1,C(54,64,78))
      for _,p in ipairs({{x+5,y+4},{x+56,y+4},{x+5,y+37},{x+56,y+37}}) do R(p[1],p[2],2,2,C(72,80,94)) end
    end
  end
  R(0,206,W,10,C(40,47,58)) O(0,206,W,10,C(18,22,30))
end)
paint(spr:newLayer(),"Floor",function()
  R(0,216,W,4,C(26,31,40)) R(0,220,W,1,C(8,10,14))
  for y=236,278,14 do R(0,y,W,1,C(17,21,28)) end
  for x=0,W-1,48 do R(x,221,1,63,C(16,19,26)) end
end)
paint(spr:newLayer(),"Far Relay Cabinet",function()
  B(28,48,80,88,C(24,29,37),C(18,22,28))
  B(35,55,66,74,C(18,22,28),C(20,24,32))
  R(42,62,52,2,C(40,47,58))
  for y=69,110,14 do
    B(42,y,22,10,C(54,60,70),C(18,22,28))
    R(46,y+3,14,1,C(102,99,91))
  end
  for _,y in ipairs({62,122}) do R(64,y,4,7,C(150,116,56)) end
  R(52,136,34,4,C(40,47,58))
end)
paint(spr:newLayer(),"Synoptic Board",function()
  B(324,30,220,90,C(24,29,37),C(18,22,28))
  B(332,37,204,76,C(18,22,28),C(20,24,32))
  R(344,48,178,2,C(54,64,78))
  R(350,66,146,2,C(40,47,58))
  R(350,88,164,2,C(40,47,58))
  R(362,50,2,17,C(54,64,78)) R(414,50,2,17,C(54,64,78))
  R(478,50,2,17,C(54,64,78)) R(502,68,2,21,C(54,64,78))
  R(388,68,2,20,C(54,64,78)) R(450,68,2,20,C(54,64,78))
  R(372,72,16,2,C(54,64,78)) R(416,78,34,2,C(54,64,78))
  R(452,92,22,2,C(54,64,78))
  for _,x in ipairs({358,410,474,514}) do
    B(x,102,8,5,C(54,60,70),C(18,22,28))
    R(x+2,103,4,2,C(102,99,91))
  end
  for _,p in ipairs({{364,68},{416,80},{480,68}}) do
    B(p[1],p[2],5,5,C(150,116,56),C(96,72,34))
  end
end)
paint(spr:newLayer(),"Control Console Banks",function()
  local body,outline,face=C(24,29,37),C(18,22,28),C(54,60,70)
  B(48,166,244,44,body,outline)
  B(42,155,256,13,C(44,56,62),outline)
  R(48,156,244,2,C(54,64,78))
  B(58,166,218,22,C(18,22,28),C(20,24,32))
  for _,x in ipairs({68,112,156}) do
    B(x,168,30,18,face,C(18,22,28))
    O(x+5,170,14,14,C(130,126,114))
    R(x+12,172,2,8,C(102,99,91))
    R(x+9,179,8,1,C(54,64,78))
  end
  R(206,169,58,2,C(40,47,58))
  R(206,176,58,2,C(40,47,58))
  for _,x in ipairs({214,230,246,262}) do
    R(x,171,3,3,C(150,116,56))
    R(x,178,3,3,C(54,60,70))
  end
  B(76,192,76,12,C(36,46,52),C(18,22,28))
  B(172,192,76,12,C(36,46,52),C(18,22,28))
  R(82,196,64,1,C(54,64,78)) R(178,196,64,1,C(54,64,78))
  B(402,177,132,32,C(24,29,37),C(18,22,28))
  B(396,169,144,10,C(44,56,62),C(18,22,28))
  R(402,170,132,2,C(54,64,78))
  for _,x in ipairs({414,438,462,486}) do
    B(x,181,16,15,C(54,60,70),C(18,22,28))
    R(x+4,185,8,1,C(102,99,91))
    R(x+7,183,2,7,C(130,126,114))
  end
end)
paint(spr:newLayer(),"Foreground Console Cables",function()
  R(48,211,244,4,C(18,22,28)) R(48,211,244,1,C(40,47,58))
  R(406,210,126,4,C(18,22,28)) R(406,210,126,1,C(40,47,58))
  for _,x in ipairs({70,270,420,520}) do
    R(x,207,3,7,C(36,46,52))
    R(x-3,213,9,2,C(18,22,28))
  end
  R(284,177,28,2,C(58,68,76))
  R(310,177,2,18,C(58,68,76))
  R(302,193,10,2,C(58,68,76))
end)
paint(spr:newLayer(),"Brass Details",function()
  local b,bd,bh=C(150,116,56),C(96,72,34),C(190,156,86)
  local function F(x,y,w,h) B(x,y,w,h,b,bd) R(x+1,y+1,w-2,1,bh) end
  for _,x in ipairs({22,116,214,362,460,552}) do F(x,28,4,12) end
  for _,p in ipairs({{96,155},{140,155},{184,155},{502,169}}) do
    F(p[1],p[2],3,3)
  end
  for x=8,W-8,32 do R(x,12,2,2,bh) end
end)

app.activeLayer=spr.layers[1]
app.command.BackgroundFromLayer()
local out=app.params.out
spr:saveAs(app.fs.joinPath(out,"subestacao-sala-controle.aseprite"))
spr:saveCopyAs(app.fs.joinPath(out,"subestacao-sala-controle.png"))
