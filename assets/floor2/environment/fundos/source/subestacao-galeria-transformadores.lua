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
paint(spr:newLayer(),"Far Cable Trays",function()
  local steel,shade,edge=C(58,68,76),C(34,40,48),C(86,98,106)
  R(18,38,540,8,steel) R(18,38,540,2,edge) R(18,44,540,2,shade)
  R(18,82,540,6,steel) R(18,82,540,1,edge) R(18,87,540,1,shade)
  for _,x in ipairs({38,128,218,358,448,538}) do
  R(x,46,4,36,steel) R(x+1,48,1,32,edge)
    B(x-4,78,12,8,C(40,47,58),C(20,24,32))
  end
  R(66,46,6,36,C(44,56,62)) R(68,46,2,36,C(86,98,106))
  R(274,46,6,36,C(44,56,62)) R(276,46,2,36,C(86,98,106))
end)
paint(spr:newLayer(),"Transformer Assemblies",function()
  local shell,outline,shadow=C(44,56,62),C(16,20,26),C(24,29,37)
  local fin,light=C(36,46,52),C(60,74,80)
  local function transformer(x,w,h)
    local y=210-h
    B(x,y,w,h,shell,outline)
    B(x+8,y-9,w-16,10,C(52,64,70),outline)
    R(x+10,y+8,w-20,2,C(52,64,70))
    R(x+6,y+h-12,w-12,5,shadow)
    for fx=x+12, x+w-16, 10 do
      R(fx,y+18,5,h-34,fin)
      R(fx,y+18,1,h-34,light)
    end
    B(x+14,y+13,w-28,7,C(24,29,37),C(20,24,32))
    R(x+18,y+h-5,w-36,2,C(44,56,62))
  end
  transformer(38,144,58)
  transformer(394,144,66)
  for _,x in ipairs({62,96,130,418,452,486}) do
    B(x,132,10,17,C(54,60,70),C(18,22,28))
    R(x+2,129,6,4,C(102,99,91))
  end
  for _,x in ipairs({52,168,408,524}) do
    R(x,202,3,8,C(44,56,62))
    R(x-4,208,11,2,C(18,22,28))
  end
end)
paint(spr:newLayer(),"Copper Conduits",function()
  local copper,dark,bright=C(150,116,56),C(96,72,34),C(190,156,86)
  R(24,62,26,4,copper) R(24,62,26,1,bright) R(24,65,26,1,dark)
  R(50,62,4,46,copper) R(51,64,1,42,bright) R(53,108,42,4,copper)
  R(530,62,22,4,copper) R(530,62,22,1,bright) R(530,65,22,1,dark)
  R(526,64,4,45,copper) R(527,66,1,41,bright) R(484,106,42,4,copper)
  R(74,116,2,23,copper) R(75,116,1,20,bright)
  R(500,116,2,18,copper) R(501,116,1,16,bright)
  for _,p in ipairs({{47,61},{50,61},{526,61},{529,61},{70,113},{496,113}}) do
    B(p[1],p[2],7,6,C(96,72,34),dark)
  end
end)
paint(spr:newLayer(),"Brass Details",function()
  local b,bd,bh=C(150,116,56),C(96,72,34),C(190,156,86)
  local function F(x,y,w,h) B(x,y,w,h,b,bd) R(x+1,y+1,w-2,1,bh) end
  for _,x in ipairs({22,116,214,362,460,552}) do F(x,28,4,12) end
  for _,x in ipairs({56,168,408,520}) do F(x,178,4,9) end
  F(78,164,28,5) R(82,166,20,1,bd)
  F(446,166,28,5) R(450,168,20,1,bd)
  for x=8,W-8,32 do R(x,12,2,2,bh) end
end)

app.activeLayer=spr.layers[1]
app.command.BackgroundFromLayer()
local out=app.params.out
spr:saveAs(app.fs.joinPath(out,"subestacao-galeria-transformadores.aseprite"))
spr:saveCopyAs(app.fs.joinPath(out,"subestacao-galeria-transformadores.png"))
