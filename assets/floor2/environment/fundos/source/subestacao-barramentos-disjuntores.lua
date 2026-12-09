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
paint(spr:newLayer(),"High Copper Busbars",function()
  local b,bd,bh=C(150,116,56),C(96,72,34),C(190,156,86)
  R(36,31,504,5,bd) R(38,31,500,2,b)
  R(36,43,504,5,bd) R(38,43,500,2,b)
  R(56,57,464,4,bd) R(58,57,460,1,b)
  for _,x in ipairs({62,162,262,362,462,512}) do
    B(x,24,18,11,C(54,60,70),C(18,22,28))
    B(x+3,35,12,10,C(114,111,99),C(70,66,58))
    R(x+7,45,4,12,bd) R(x+8,45,2,10,b)
    B(x+5,55,8,7,C(54,60,70),C(18,22,28))
  end
  for _,x in ipairs({120,220,320,420}) do
    R(x,35,3,8,b) R(x,47,3,8,b)
    B(x-3,39,10,5,C(54,60,70),C(18,22,28))
  end
end)
paint(spr:newLayer(),"Breaker Cabinet Row",function()
  local function cabinet(x)
    B(x,68,122,120,C(24,29,37),C(18,22,28))
    B(x+7,75,108,106,C(18,22,28),C(20,24,32))
    R(x+12,80,98,2,C(38,45,56))
    R(x+12,168,98,3,C(40,47,58))
    R(x+13,80,4,86,C(40,46,56))
    R(x+107,80,4,86,C(40,46,56))
    for _,bx in ipairs({x+20,x+104}) do
      R(bx,86,2,2,C(72,80,94))
      R(bx,158,2,2,C(72,80,94))
    end
    B(x+20,90,82,64,C(24,29,37),C(20,24,32))
    for _,px in ipairs({x+31,x+83}) do
      for step=0,2 do
        B(px,95+step*17,14,10,C(62,67,74),C(36,42,50))
        R(px+3,97+step*17,8,1,C(78,82,87))
      end
    end
    for step=0,2 do
      local y=96+step*17
      B(x+56,y,12,10,C(36,42,50),C(20,24,32))
      R(x+58,y+7,8,1,C(58,65,72))
      R(x+59,y+5,2,2,C(72,63,47))
      R(x+61,y+3,2,3,C(88,68,38))
      R(x+61,y+2,4,2,C(96,72,34))
    end
    B(x+50,157,22,8,C(40,47,58),C(18,22,28))
    for bx=x+16,x+102,22 do R(bx,178,3,3,C(102,99,91)) end
  end
  for i=0,3 do cabinet(20+i*136) end
end)
paint(spr:newLayer(),"Foreground Cabinet Foundations",function()
  for i=0,3 do
    local x=20+i*136
    R(x+6,188,110,5,C(18,22,28))
    R(x+12,193,98,7,C(24,29,37))
    R(x+18,200,4,10,C(54,60,70))
    R(x+102,200,4,10,C(54,60,70))
    R(x+10,209,104,2,C(18,22,28))
  end
  R(0,212,576,3,C(18,22,28))
end)
paint(spr:newLayer(),"Brass Details",function()
  local b,bd,bh=C(150,116,56),C(96,72,34),C(190,156,86)
  local function F(x,y,w,h) B(x,y,w,h,b,bd) R(x+1,y+1,w-2,1,bh) end
  for _,x in ipairs({22,116,214,362,460,552}) do F(x,28,4,12) end
  for _,x in ipairs({72,208,344,480}) do F(x,70,3,4) end
  for x=8,W-8,32 do R(x,12,2,2,bh) end
end)

app.activeLayer=spr.layers[1]
app.command.BackgroundFromLayer()
local out=app.params.out
spr:saveAs(app.fs.joinPath(out,"subestacao-barramentos-disjuntores.aseprite"))
spr:saveCopyAs(app.fs.joinPath(out,"subestacao-barramentos-disjuntores.png"))
