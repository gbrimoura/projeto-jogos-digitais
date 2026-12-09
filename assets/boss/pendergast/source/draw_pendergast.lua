-- Segunda iteração de Pendergast: atlas ampliado e poses com silhuetas distintas.
-- Paleta travada a partir dos chefes atuais; desenho integral em pixels nativos.
local out = assert(app.params.out, "Use --script-param out=<pasta assets/boss/pendergast>")
local preview = app.params.preview or "C:/Users/danie/AppData/Local/Temp/claude/s/819599395969/scratchpad/boss-a2"
local supervisorPath = app.params.supervisor or "C:/Users/danie/Documents/ChatGPT/TEC - Jogos/projeto-jogos-digitais/assets/enemy/supervisor/boiler-frames.png"
local regentPath = app.params.regent or "C:/Users/danie/Documents/ChatGPT/TEC - Jogos/projeto-jogos-digitais/assets/floor2/sprites/regente-de-cobre.png"
local pc = app.pixelColor

local hex = {
  ink=0x00000D, shadow=0x192031, steel=0x373F4D, gray=0x738291,
  shade=0xCFC3B7, ivory=0xF5E9D8, light=0xFFFCF0,
  rust=0x70432C, copper=0x925A36, bronze=0xB37949, gold=0xF5A84F,
  maroon=0x8B303A, red=0xD94B4B, coral=0xFF7256, heat=0xFE5B01,
  amber=0xFFD277, teal=0x247D97, cyan=0x00ECFD, mint=0xB6FFEB,
  navy=0x18212C, night=0x10131C, window=0x223744,
}
local C={}
for name,v in pairs(hex) do C[name]=pc.rgba((v>>16)&255,(v>>8)&255,v&255,255) end

local W,H=144,120
local im
local dx,dy=0,0

local function rect(c,x,y,w,h)
  x=math.floor(x); y=math.floor(y); w=math.floor(w); h=math.floor(h)
  if w<=0 or h<=0 then return end
  for yy=math.max(0,y+dy),math.min(im.height-1,y+dy+h-1) do
    for xx=math.max(0,x+dx),math.min(im.width-1,x+dx+w-1) do im:drawPixel(xx,yy,C[c]) end
  end
end

local function line(c,x0,y0,x1,y1,thick)
  x0=math.floor(x0+0.5); y0=math.floor(y0+0.5); x1=math.floor(x1+0.5); y1=math.floor(y1+0.5)
  local ax,ay=x0,y0
  local ddx=math.abs(x1-x0); local sx=x0<x1 and 1 or -1
  local ddy=-math.abs(y1-y0); local sy=y0<y1 and 1 or -1
  local err=ddx+ddy; thick=thick or 1
  while true do
    rect(c,x0-math.floor((thick-1)/2),y0-math.floor((thick-1)/2),thick,thick)
    if x0==x1 and y0==y1 then break end
    local e2=2*err
    if e2>=ddy then err=err+ddy; x0=x0+sx end
    if e2<=ddx then err=err+ddx; y0=y0+sy end
  end
end

local function poly(c,pts)
  local py={}
  local minY,maxY=H,-1
  for i,p in ipairs(pts) do py[i]={p[1],p[2]+dy}; minY=math.min(minY,py[i][2]); maxY=math.max(maxY,py[i][2]) end
  for y=math.max(0,math.floor(minY)),math.min(im.height-1,math.ceil(maxY)) do
    local xs={}
    for i,a in ipairs(py) do
      local b=py[i%#py+1]
      if (a[2]>y+0.5) ~= (b[2]>y+0.5) then xs[#xs+1]=a[1]+dx+(b[1]-a[1])*(y+0.5-a[2])/(b[2]-a[2]) end
    end
    table.sort(xs)
    for i=1,#xs,2 do
      if xs[i+1] then
        local x=math.ceil(xs[i]-0.5); local e=math.ceil(xs[i+1]-0.5)
        rect(c,x-dx,y-dy,e-x,1)
      end
    end
  end
end

local function ellipse(c,cx,cy,rx,ry)
  if rx<=0 or ry<=0 then return end
  for y=math.max(0,math.floor(cy+dy-ry)),math.min(im.height-1,math.ceil(cy+dy+ry)) do
    for x=math.max(0,math.floor(cx+dx-rx)),math.min(im.width-1,math.ceil(cx+dx+rx)) do
      local xx=(x-(cx+dx))/rx; local yy=(y-(cy+dy))/ry
      if xx*xx+yy*yy<=1 then im:drawPixel(x,y,C[c]) end
    end
  end
end

local function ring(fill,edge,cx,cy,rx,ry,th)
  ellipse(edge,cx,cy,rx,ry); ellipse(fill,cx,cy,rx-th,ry-th)
end

local function bolt(x,y)
  rect("ink",x-2,y-2,5,5); rect("gold",x-1,y-1,2,2); rect("light",x-1,y-1,1,1)
end

local function drawTracks()
  poly("ink",{{25,96},{115,96},{126,105},{122,117},{114,119},{23,119},{16,112},{18,103}})
  poly("steel",{{27,100},{113,100},{121,106},{118,114},{111,116},{26,116},{20,111},{22,104}})
  rect("shadow",26,103,87,9); rect("gray",28,101,83,2)
  rect("ink",25,113,90,3); rect("bronze",30,114,81,1)
  for x=28,108,10 do
    rect("ink",x,104,7,8); rect("steel",x+1,105,5,5); rect("gray",x+1,105,4,1)
    rect("ink",x+6,111,2,2); rect("gold",x+6,111,1,1)
  end
  ring("steel","ink",31,109,7,7,2); ring("bronze","ink",31,109,3,3,1)
  ring("steel","ink",111,109,7,7,2); ring("bronze","ink",111,109,3,3,1)
  for x=43,99,14 do
    rect("ink",x,105,5,6); rect("gold",x+1,106,3,1); rect("gray",x+1,108,3,2)
  end
end

local function drawStacks(action,n)
  -- Chaminés curtas e escalonadas, visíveis atrás do capataz.
  rect("ink",28,27,13,31); rect("steel",31,31,7,26); rect("bronze",32,33,2,21)
  rect("ink",26,24,17,6); rect("gray",28,25,13,2); rect("gold",29,25,8,1)
  rect("ink",38,19,11,37); rect("steel",41,23,5,33); rect("copper",42,25,2,28)
  rect("ink",36,17,15,6); rect("gray",38,18,11,2); rect("gold",39,18,7,1)
  rect("ink",98,31,10,25); rect("steel",101,34,4,22); rect("bronze",102,36,1,16)
  rect("ink",96,28,14,6); rect("gray",98,29,10,2)
  if action=="idle" and n==2 then
    ellipse("gray",39,12,3,2); ellipse("shade",37,7,2,2); ellipse("gray",42,3,3,2)
  elseif action=="defeat" and n>=3 then
    ellipse("gray",43,9+n,5,3); ellipse("shade",49,5+n,4,3)
    if n>=4 then ellipse("gray",34,4+n,3,2) end
  elseif action=="fire" and n==1 then
    rect("heat",39,11,2,4); rect("amber",37,8,2,4)
  end
  for _,p in ipairs({{29,36},{40,28},{99,38}}) do bolt(p[1],p[2]) end
end

local function drawSuit(action)
  -- Tronco humano visível acima da escrivaninha, separado do corpo mecânico.
  poly("ink",{{44,43},{53,39},{86,39},{96,46},{99,62},{91,70},{47,70},{39,61}})
  poly("shadow",{{47,45},{55,42},{84,42},{92,48},{94,61},{88,66},{50,66},{44,60}})
  poly("steel",{{48,45},{57,43},{65,47},{69,62},{52,63},{46,58}})
  poly("steel",{{82,43},{90,47},{92,58},{87,63},{72,62},{76,47}})
  poly("ivory",{{62,45},{77,45},{82,58},{69,64},{58,58}})
  poly("ink",{{63,45},{77,45},{78,57},{69,62},{61,56}})
  poly("ivory",{{65,47},{75,47},{77,55},{69,59},{63,55}})
  poly("maroon",{{66,50},{74,50},{77,64},{70,68},{63,64}})
  rect("red",67,51,6,10); rect("coral",68,52,2,4); rect("gold",69,63,3,2)
  line("bronze",53,46,60,53,2); line("bronze",82,45,77,53,2)
  rect("gold",53,56,3,2); rect("gold",84,56,3,2)
  if action=="hurt" then rect("coral",47,53,4,3) end
end

local function drawDesk()
  -- Carcaça baixa, larga e blindada com frente de escrivaninha.
  poly("ink",{{23,59},{106,59},{119,67},{122,91},{113,101},{26,101},{17,93},{18,69}})
  poly("steel",{{26,62},{104,62},{115,69},{117,89},{110,97},{28,97},{22,91},{22,71}})
  poly("shadow",{{28,66},{104,66},{111,71},{113,87},{107,93},{30,93},{26,88},{26,72}})
  rect("gray",28,64,75,2); rect("bronze",25,60,89,4); rect("gold",29,60,82,1)
  rect("ink",25,67,88,2); rect("steel",27,68,83,2)
  -- Gavetas laterais, cada uma com puxador e reforços.
  rect("ink",30,69,28,20); rect("copper",32,71,24,16); rect("steel",34,73,20,12)
  rect("bronze",35,73,18,2); rect("shadow",35,77,18,6); rect("gold",39,80,11,3)
  rect("ink",83,69,27,20); rect("copper",85,71,23,16); rect("steel",87,73,19,12)
  rect("bronze",88,73,17,2); rect("shadow",88,77,17,6); rect("gold",91,80,11,3)
  rect("ink",29,91,81,3); rect("gray",32,91,75,1); rect("copper",31,95,76,2)
  for _,p in ipairs({{28,65},{111,65},{27,89},{112,89},{37,94},{101,94},{59,64},{78,64}}) do bolt(p[1],p[2]) end
  -- Dobradiças e pequenas placas laterais.
  rect("ink",18,68,7,17); rect("bronze",19,69,4,14); rect("gold",20,72,2,3)
  rect("ink",113,70,7,14); rect("gray",115,71,3,12); rect("gold",116,74,1,4)
  rect("ink",45,65,12,2); rect("gray",47,65,8,1)
  rect("ink",85,65,12,2); rect("gray",87,65,8,1)
end

local function drawPapers(action,n)
  -- Livro-razão preso à borda com clipe de latão, sem texto miúdo.
  poly("ink",{{29,57},{43,56},{48,60},{47,80},{32,82},{28,77}})
  poly("ivory",{{31,59},{42,58},{45,61},{44,77},{33,79},{30,76}})
  rect("gray",33,62,9,1); rect("gray",33,65,8,1); rect("shade",33,68,9,1)
  rect("gray",33,71,6,1); rect("gold",33,75,8,1); rect("ink",35,58,3,2)
  rect("gold",36,57,3,2); rect("steel",44,62,2,12)
  if action=="fire" and n==1 then rect("ivory",30,55,10,2) end
end

local function drawLamp(action,n)
  rect("ink",94,43,6,13); rect("bronze",96,44,2,11); rect("gold",97,45,1,7)
  rect("ink",89,41,16,4); rect("steel",91,42,12,2)
  poly("ink",{{87,40},{91,33},{104,33},{108,40},{106,43},{89,43}})
  poly("bronze",{{90,39},{93,35},{102,35},{105,39},{103,41},{91,41}})
  rect((action=="idle" and n==1) and "light" or "gold",94,35,7,2)
  rect("amber",92,38,10,2); rect("light",95,37,4,1)
  if action=="hurt" then rect("coral",93,33,3,2) end
  bolt(97,46)
end

local function drawCore(action,n)
  if action=="stagger" or (action=="defeat" and n<3) then
    -- Escotilha bipartida aberta; o núcleo toma o centro da frente.
    local gap=math.min(n*2,6)
    poly("ink",{{55-gap,66},{66-gap,66},{67-gap,88},{61-gap,93},{54-gap,88}})
    poly("steel",{{57-gap,68},{64-gap,68},{65-gap,86},{60-gap,89},{56-gap,86}})
    rect("gray",58-gap,69,4,14); rect("gold",61-gap,72,2,11)
    poly("ink",{{78+gap,66},{89+gap,66},{90+gap,88},{83+gap,93},{77+gap,88}})
    poly("steel",{{80+gap,68},{87+gap,68},{88+gap,86},{83+gap,89},{79+gap,86}})
    rect("gray",82+gap,69,4,14); rect("gold",81+gap,72,2,11)
    ring("teal","ink",72,79,12,16,2)
    ellipse("cyan",72,79,8,12); rect("mint",69,70,5,13); rect("light",70,71,3,6)
    rect("mint",70,84,4,4)
    if n%2==0 then line("cyan",56,66,50,61,2); line("mint",88,66,94,60,1) end
    if action=="defeat" and n==2 then rect("shadow",66,77,12,6); rect("steel",68,78,8,3) end
  elseif action=="defeat" and n>=3 then
    poly("ink",{{61,66},{83,66},{87,72},{86,88},{81,93},{63,93},{58,88},{58,72}})
    poly("steel",{{63,68},{81,68},{84,73},{83,87},{79,90},{65,90},{61,87},{60,73}})
    rect("gray",64,69,16,2); rect("shadow",64,73,17,15); rect("steel",67,76,11,2)
    rect("night",68,79,9,6); rect("rust",70,81,5,2)
    if n>=5 then line("coral",67,76,72,81,2); line("gray",78,83,83,86,1) end
  else
    poly("ink",{{61,66},{83,66},{87,72},{86,88},{81,93},{63,93},{58,88},{58,72}})
    poly("bronze",{{63,68},{81,68},{84,73},{83,87},{79,90},{65,90},{61,87},{60,73}})
    rect("gold",64,69,16,2); rect("ink",63,73,19,14); rect("shadow",65,75,15,10)
    rect("teal",67,76,11,9); rect("cyan",69,77,7,7); rect("mint",70,78,4,4)
    rect("light",70,78,2,2); rect("ink",60,78,3,8); rect("gold",83,78,3,8)
    if action=="hurt" and n%2==0 then line("coral",63,70,59,66,1) end
  end
end

local function drawHead(expression,drop)
  drop=drop or 0
  local function R(c,x,y,w,h) rect(c,x,y+drop,w,h) end
  local function P(c,pts)
    local q={}; for i,p in ipairs(pts) do q[i]={p[1],p[2]+drop} end; poly(c,q)
  end
  local function L(c,x1,y1,x2,y2,t) line(c,x1,y1+drop,x2,y2+drop,t) end
  -- Quepe de capataz com pala larga e placa de latão.
  P("ink",{{51,13},{54,6},{65,2},{82,3},{91,10},{94,17},{85,21},{53,20},{44,18}})
  P("steel",{{54,12},{57,7},{66,4},{81,5},{88,11},{90,15},{83,18},{55,17}})
  R("gold",65,6,13,3); R("bronze",67,9,9,4); R("light",68,9,5,1)
  R("ink",45,17,49,6); R("bronze",48,18,42,2); R("gold",53,17,32,1)
  bolt(57,11); bolt(84,12)
  -- Orelhas, costeletas e rosto largo.
  P("ink",{{51,17},{87,17},{93,23},{92,39},{87,49},{80,53},{61,52},{52,47},{47,39},{48,24}})
  P("shade",{{53,20},{86,20},{89,25},{89,38},{84,46},{78,49},{62,49},{55,45},{51,38},{52,25}})
  P("ivory",{{56,21},{72,20},{68,31},{55,34},{53,27}})
  R("copper",48,28,5,9); R("gold",49,30,2,4); R("copper",88,28,5,9)
  R("ink",50,20,4,14); R("ink",86,20,4,14)
  -- Óculos âmbar legíveis com duas lentes grandes e sobrancelha marcada.
  R("ink",51,23,19,12); R("ink",73,23,19,12)
  R("amber",53,25,15,8); R("gold",75,25,15,8)
  R("maroon",55,27,6,4); R("copper",77,27,6,4)
  R("ink",57,28,3,3); R("ink",79,28,3,3)
  R("light",54,25,5,2); R("light",76,25,5,2)
  R("ink",69,27,6,4); R("bronze",69,29,5,2)
  R("ink",52,21,17,3); R("ink",74,21,17,3)
  -- Nariz, bigode cheio com pontas curvadas e queixo quadrado.
  P("bronze",{{68,32},{75,32},{77,37},{73,40},{68,39},{66,36}})
  R("gold",69,33,3,2); R("copper",72,36,3,2)
  P("ink",{{57,36},{63,37},{69,39},{74,38},{80,36},{86,37},{84,42},{80,44},{74,43},{70,45},{65,43},{60,44},{56,41}})
  R("steel",62,39,5,1); R("steel",75,39,5,1)
  P("shade",{{59,43},{66,45},{71,44},{77,45},{84,43},{82,48},{77,51},{64,51},{60,48}})
  if expression=="shout" then
    R("ink",66,45,13,7); R("maroon",68,46,9,5); R("ivory",68,46,8,2)
    R("red",70,49,5,1); R("light",69,46,4,1)
  elseif expression=="startled" then
    R("ink",68,44,9,7); R("maroon",70,45,5,5); R("ivory",70,45,5,2)
  elseif expression=="hurt" then
    R("ink",67,46,12,3); R("maroon",69,47,8,1)
  elseif expression=="down" then
    R("ink",57,25,14,2); R("ink",75,25,14,2)
    R("ink",67,46,11,2); R("copper",69,47,7,1)
  else
    R("ink",67,46,12,2); R("copper",70,47,6,1)
  end
  R("gold",61,49,19,2); R("bronze",64,51,13,1)
end

local function drawArm(x1,y1,x2,y2,x3,y3,handX,handY)
  line("ink",x1,y1,x2,y2,11); line("steel",x1,y1,x2,y2,7); line("bronze",x1,y1,x2,y2,3)
  ring("steel","ink",x2,y2,6,6,2); ring("gold","ink",x2,y2,2,2,1)
  line("ink",x2,y2,x3,y3,8); line("bronze",x2,y2,x3,y3,5); line("steel",x2,y2,x3,y3,2)
  ring("steel","ink",x3,y3,5,5,2); bolt(x3,y3)
  line("ink",x3,y3,handX,handY,7); line("copper",x3,y3,handX,handY,4)
  ring("bronze","ink",handX,handY,5,5,2); rect("gold",handX-2,handY-2,3,2)
end

local function drawPaddle(cx,cy,mode)
  local rx,ry=22,29
  if mode=="wide" then rx,ry=24,16 end
  if mode=="diagonal" then rx,ry=22,27 end
  ring("gold","ink",cx,cy,rx,ry,3)
  ring("red","bronze",cx,cy,rx-3,ry-3,2)
  ellipse("maroon",cx-2,cy+3,rx-7,math.max(2,ry-8))
  -- Relevo em blocos, não textura filtrada.
  for yy=-ry+7,ry-6,6 do
    local half=math.max(3,rx-7-math.abs(yy)*0.35)
    rect("coral",cx-half,cy+yy,math.max(2,math.floor(half*0.55)),2)
    rect("red",cx+2,cy+yy,math.max(2,math.floor(half*0.45)),2)
  end
  for _,p in ipairs({{-rx+3,0},{rx-4,0},{0,-ry+3},{0,ry-4}}) do bolt(cx+p[1],cy+p[2]) end
  if mode=="wide" then
    poly("ink",{{cx-2,cy+ry-2},{cx+7,cy+ry-2},{cx+12,cy+ry+8},{cx+8,cy+ry+11},{cx-4,cy+ry+4}})
    line("bronze",cx+1,cy+ry,cx+8,cy+ry+8,4); line("steel",cx+1,cy+ry,cx+8,cy+ry+8,2)
    ring("gold","ink",cx+7,cy+ry+7,5,5,2)
  else
    poly("ink",{{cx-6,cy+ry-1},{cx+6,cy+ry-1},{cx+8,cy+ry+10},{cx+4,cy+ry+15},{cx-4,cy+ry+15},{cx-8,cy+ry+10}})
    rect("bronze",cx-4,cy+ry+2,8,10); rect("gold",cx-3,cy+ry+4,5,6)
    rect("ink",cx-5,cy+ry+13,10,5); rect("steel",cx-4,cy+ry+14,8,3)
  end
end

local function drawReflector(n)
  -- Painel facetado e legível, grande o bastante para a animação de deploy.
  local oldDx=dx; dx=dx+(n==0 and 10 or (n==1 and 4 or 0))
  poly("ink",{{3,23},{29,17},{39,26},{37,57},{28,65},{2,59}})
  poly("bronze",{{6,26},{28,21},{35,28},{33,54},{27,60},{5,55}})
  poly("ivory",{{9,29},{27,25},{32,30},{30,51},{26,55},{8,51}})
  rect("gold",10,31,18,2); rect("light",11,34,16,2); rect("shade",10,39,18,2)
  rect("gold",9,45,19,2); rect("ivory",8,50,18,2)
  if n>=2 then line("cyan",13,31,29,29,1); line("cyan",14,34,32,36,1); line("mint",11,43,29,41,1) end
  rect("steel",18,60,5,8); rect("ink",14,66,13,4); rect("gold",17,64,6,2)
  for _,p in ipairs({{5,28},{31,28},{6,53},{29,55}}) do bolt(p[1],p[2]) end
  dx=oldDx
end

local function drawMagnet(cx,cy,n)
  -- Ferradura aberta para a bola, com polos vermelhos e ondas cianas.
  rect("ink",cx-13,cy-11,8,24); rect("steel",cx-11,cy-9,4,20); rect("gold",cx-10,cy-8,2,16)
  rect("ink",cx-9,cy-11,23,8); rect("steel",cx-7,cy-9,19,4); rect("gray",cx-6,cy-8,16,2)
  rect("ink",cx-9,cy+5,23,8); rect("steel",cx-7,cy+7,19,4); rect("gray",cx-6,cy+8,16,2)
  rect("maroon",cx+8,cy-11,7,8); rect("red",cx+9,cy-10,5,5); rect("coral",cx+10,cy-10,3,1)
  rect("maroon",cx+8,cy+5,7,8); rect("red",cx+9,cy+6,5,5); rect("coral",cx+10,cy+6,3,1)
  bolt(cx-9,cy); bolt(cx+2,cy-7); bolt(cx+2,cy+9)
  if n>=1 then line("cyan",cx+17,cy-5,cx+21,cy-8,2); line("mint",cx+18,cy,cx+24,cy,1) end
  if n>=2 then line("cyan",cx+17,cy+5,cx+21,cy+8,2); line("mint",cx+21,cy-3,cx+25,cy-4,1) end
  local ballX=cx+(n==3 and 27 or 30)
  ellipse("ivory",ballX,cy,5,5); ellipse("light",ballX-2,cy-2,2,2); ellipse("gold",ballX,cy,1,1)
end

local function drawCannon(action,n)
  local slide=({-12,-7,-15,-10})[n+1]
  rect("ink",95+slide,76,26,13); rect("steel",97+slide,78,22,9); rect("gray",98+slide,79,17,2)
  rect("ink",112+slide,73,22,18); rect("steel",115+slide,75,16,13); rect("gold",117+slide,76,10,2)
  rect("ink",129+slide,77,12,10); rect("bronze",130+slide,79,9,6); rect("ink",137+slide,79,5,6)
  ring("gold","ink",124+slide,85,5,5,2); bolt(119+slide,88); bolt(102+slide,87)
  if n==1 then
    poly("heat",{{142+slide,75},{139+slide,81},{143+slide,84},{138+slide,86},{142+slide,92},{134+slide,87},{131+slide,84},{136+slide,81},{133+slide,76}})
    rect("amber",138+slide,80,4,5); rect("light",140+slide,81,2,3); rect("coral",136+slide,83,2,3)
  elseif n==2 then
    rect("heat",139+slide,80,4,4); rect("amber",136+slide,79,3,6)
  end
end

local function drawLockClamps()
  for _,x in ipairs({22,110}) do
    rect("ink",x,101,13,13); rect("steel",x+2,103,9,9)
    rect("gold",x+3,104,7,3); rect("bronze",x+4,108,5,3)
    rect("ink",x-2,112,17,4); rect("gold",x+1,113,11,2)
  end
  rect("coral",65,101,13,3); rect("gold",67,102,9,1)
end

local function drawEffects(action,n)
  if action=="swing" then
    if n==2 then line("ivory",104,15,99,10,2); line("gold",108,13,105,6,1) end
    if n==3 then line("ivory",98,38,90,35,2); line("amber",103,44,96,45,1); line("gold",103,54,96,58,1) end
    if n==4 then line("coral",93,59,85,63,2); line("amber",96,66,88,71,1) end
  elseif action=="stagger" then
    line("ivory",54,15,49,10,2); line("gold",95,22,101,18,2); line("mint",71,58,71,53,2)
  elseif action=="hurt" then
    poly("maroon",{{94,50},{99,55},{95,61},{101,67},{96,73},{94,68},{96,62},{91,58}})
    rect("coral",95,59,3,5); line("amber",40,28,35,22,2); line("gold",109,37,115,32,2)
    line("cyan",72,64,69,59,1)
  elseif action=="fire" and n==1 then
    line("gold",131,71,136,68,2); line("amber",133,93,139,97,2)
  elseif action=="defeat" then
    if n>=2 then
      poly("steel",{{30,98},{40,96},{45,101},{41,105},{30,104}})
      poly("gray",{{105,99},{114,96},{120,101},{116,105},{107,105}})
      rect("bronze",35,101,7,2); rect("gold",110,101,6,2)
    end
    if n>=3 then ellipse("gray",26,87,4,3); ellipse("shade",21,82,3,2) end
    if n>=4 then ellipse("gray",96,47,4,3); ellipse("shade",101,41,3,2) end
  end
end

local function drawBoss(action,n)
  dx,dy=0,0
  if action=="hurt" then dx=(n%2==0 and -2 or 2) end
  if action=="fire" and n==2 then dx=-2 end
  if action=="stagger" and n==2 then dx=-2 end
  if action=="defeat" and n>=3 then dy=math.min(n-2,3) end

  drawStacks(action,n)
  drawTracks()
  drawSuit(action)
  drawDesk()
  drawPapers(action,n)
  drawLamp(action,n)
  drawCore(action,n)

  local expression="stern"
  if action=="swing" and n>=1 and n<=4 then expression="shout" end
  if action=="fire" and n==1 then expression="shout" end
  if action=="stagger" then expression=({"startled","shout","hurt","down"})[n+1] end
  if action=="hurt" then expression="hurt" end
  if action=="defeat" then expression="down" end
  local headDrop=(action=="defeat" and math.min(n*2,8) or 0)
  drawHead(expression,headDrop)

  -- Braço esquerdo muda entre guarda, refletor e apoio de rotação.
  if action=="deploy" then
    drawReflector(n)
    local xo=(n==0 and 10 or (n==1 and 4 or 0))
    drawArm(40,61,34+xo,64,28+xo,68,25+xo,68)
    rect("ivory",22+xo,65,7,5); rect("steel",20+xo,67,6,4)
  elseif action=="rotate_brace" then
    drawArm(34,62,19,74,9,87,7,94)
    drawArm(108,62,124,74,135,87,138,94)
    drawLockClamps()
  elseif action=="stagger" then
    local poses={{35,65,24,77,19,87},{35,65,19,72,13,79},{35,65,22,82,18,92},{35,65,28,77,22,84}}
    local p=poses[n+1]
    drawArm(35,65,p[3],p[4],p[5],p[6],p[5]-2,p[6]+3)
  elseif action=="magnet" then
    local center=({18,24,30,28})[n+1]
    drawArm(35,64,27,69,center-9,75,center-12,78)
    drawMagnet(center,78,n)
  elseif action=="defeat" then
    drawArm(35,64,24,80,18,91,16,94)
  else
    drawArm(35,64,24,76,20,85,18,89)
  end

  -- Rebatida: braço direito articulado e raquete gigante em poses nomeadas.
  if action=="swing" then
    local poses={
      {119,31,"tall",108,47,121,56},
      {116,31,"tall",105,45,120,57},
      {117,36,"diagonal",110,49,124,68},
      {118,55,"wide",106,50,126,76},
      {109,62,"wide",100,51,117,82},
      {120,29,"tall",107,47,121,59},
    }
    local p=poses[n+1]
    drawArm(106,59,p[4],p[5],p[6],p[7],p[6],p[7])
    local gripX,gripY=p[1],p[2]+37
    if p[3]=="wide" then gripX,gripY=p[1]+7,p[2]+23 end
    line("ink",p[6],p[7],gripX,gripY,6); line("bronze",p[6],p[7],gripX,gripY,3)
    drawPaddle(p[1],p[2],p[3])
  elseif action=="stagger" then
    local poses={{118,45,116,62,123,68},{120,45,117,60,124,67},{119,49,115,67,122,73},{117,47,113,64,120,70}}
    local p=poses[n+1]
    drawArm(106,59,p[3],p[4],p[5],p[6],p[5],p[6])
    line("ink",p[5],p[6],p[1]+7,p[2]+23,6); line("bronze",p[5],p[6],p[1]+7,p[2]+23,3)
    drawPaddle(p[1],p[2],"wide")
  elseif action=="deploy" then
    drawArm(106,59,117,49,122,53,124,56); line("ink",124,56,126,57,4)
    drawPaddle(119,31,"tall")
  elseif action=="magnet" then
    drawArm(106,59,116,47,120,52,121,56); line("ink",121,56,123,57,5)
    drawPaddle(119,31,"tall")
  elseif action=="fire" then
    drawArm(106,59,116,47,120,52,121,56); line("ink",121,56,123,57,5)
    drawPaddle(119,31,"tall")
    drawCannon(action,n)
  elseif action=="rotate_brace" then
    drawArm(106,59,119,54,132,49,138,47)
    line("ink",124,47,125,53,5); line("bronze",124,47,125,53,3)
    drawPaddle(118,30,"wide")
  elseif action=="hurt" then
    drawArm(106,59,116,67,120,78,122,82)
    line("ink",122,82,125,61,5); line("bronze",122,82,125,61,3)
    drawPaddle(118,37,"wide")
  elseif action=="defeat" then
    if n<4 then
      drawArm(106,59,116,70,120,83,121,89)
      line("ink",121,89,125,90,5); line("bronze",121,89,125,90,3)
      drawPaddle(118,67,"wide")
    else
      drawArm(107,62,119,78,126,91,129,98)
      line("ink",129,98,122,104,5); line("bronze",129,98,122,104,3)
      drawPaddle(115,101,"wide")
    end
  else
    drawArm(106,59,116,47,120,52,121,56)
    line("ink",121,56,123,58,5); line("bronze",121,56,123,58,3)
    drawPaddle(119,31,"tall")
  end

  if action=="rotate_brace" then
    rect("gold",16,96,10,3); rect("gold",116,96,11,3)
  elseif action=="hurt" and n==1 then
    line("light",101,45,98,40,1); line("light",47,31,43,27,1)
  end
  drawEffects(action,n)
  dx,dy=0,0
end

local anims={
  {name="idle",count=4,durations={160,150,170,190},fps=7},
  {name="swing",count=6,durations={110,90,60,70,100,150},fps=10},
  {name="stagger",count=4,durations={100,110,120,170},fps=8},
  {name="deploy",count=4,durations={150,110,110,170},fps=7},
  {name="magnet",count=4,durations={150,100,100,180},fps=7},
  {name="fire",count=4,durations={100,70,90,160},fps=10},
  {name="rotate_brace",count=4,durations={150,130,130,180},fps=7},
  {name="hurt",count=3,durations={80,100,160},fps=9},
  {name="defeat",count=6,durations={130,130,160,180,200,280},fps=7},
}

local COLS,ROWS=13,3
local sheet=Image(W*COLS,H*ROWS)
local sprite=Sprite(W,H,ColorMode.RGB)
sprite.layers[1].name="Pendergast — capataz-mor"
local flat,frameIndex,ranges={},0,{}
for _,a in ipairs(anims) do
  local first=frameIndex+1
  for n=0,a.count-1 do
    im=Image(W,H); drawBoss(a.name,n)
    if frameIndex>0 then sprite:newEmptyFrame() end
    sprite:newCel(sprite.layers[1],frameIndex+1,im,Point(0,0))
    sprite.frames[frameIndex+1].duration=a.durations[n+1]/1000
    sheet:drawImage(im,Point((frameIndex%COLS)*W,math.floor(frameIndex/COLS)*H))
    flat[#flat+1]=im; frameIndex=frameIndex+1
  end
  local tag=sprite:newTag(first,frameIndex); tag.name=a.name
  ranges[#ranges+1]={name=a.name,start=first-1,finish=frameIndex-1,fps=a.fps,durations=a.durations}
end
assert(frameIndex==39,"contagem de quadros inesperada")
assert(sprite:saveAs(out.."/pendergast.aseprite"))
assert(sheet:saveAs(out.."/pendergast.png"))

local function writePortrait()
  im=Image(48,48); W,H=48,48; dx,dy=0,0
  -- Placa escura e ombros dão contraste ao quepe e ao bigode.
  poly("ink",{{3,23},{10,18},{38,18},{45,23},{47,47},{1,47}})
  poly("steel",{{5,24},{12,20},{36,20},{43,24},{45,46},{3,46}})
  poly("shadow",{{8,34},{13,30},{35,30},{41,35},{43,47},{5,47}})
  poly("ivory",{{19,31},{29,31},{34,43},{25,47},{15,43}})
  poly("maroon",{{22,34},{26,34},{28,45},{24,47},{20,44}})
  poly("ink",{{8,13},{11,5},{20,2},{31,3},{39,8},{42,15},{37,19},{11,19}})
  poly("steel",{{11,12},{14,7},{21,4},{31,5},{37,9},{39,14},{34,17},{12,16}})
  rect("gold",20,7,12,3); rect("bronze",22,10,8,3); rect("ink",5,15,39,5); rect("gold",11,15,29,1)
  poly("ink",{{11,17},{37,17},{41,22},{40,34},{35,40},{26,42},{17,40},{10,34},{8,23}})
  poly("shade",{{13,19},{35,19},{38,23},{37,33},{33,37},{26,39},{18,37},{12,33},{11,24}})
  poly("ivory",{{15,20},{25,19},{23,27},{13,29},{12,23}})
  rect("ink",11,22,14,8); rect("ink",26,22,14,8); rect("amber",13,24,10,5); rect("gold",28,24,10,5)
  rect("maroon",15,25,5,3); rect("copper",30,25,5,3); rect("ink",16,26,2,2); rect("ink",31,26,2,2)
  rect("light",13,23,5,1); rect("light",28,23,5,1); rect("ink",23,24,5,4)
  poly("bronze",{{23,29},{28,29},{30,33},{26,35},{22,33}})
  poly("ink",{{14,31},{19,31},{24,33},{27,32},{32,31},{37,32},{35,36},{31,37},{27,36},{23,38},{18,37},{14,35}})
  rect("steel",18,33,5,1); rect("steel",29,33,5,1); rect("ink",22,37,12,4); rect("maroon",24,38,8,2); rect("ivory",24,37,7,1)
  rect("gold",20,42,13,2); bolt(9,33); bolt(39,33)
  assert(im:saveAs(out.."/pendergast-portrait.png"))
  local portrait=Sprite(48,48,ColorMode.RGB); portrait.layers[1].name="Retrato — Pendergast"
  portrait:newCel(portrait.layers[1],1,im,Point(0,0)); assert(portrait:saveAs(out.."/pendergast-portrait.aseprite"))

  im=Image(32,28); W,H=32,28; dx,dy=0,0
  poly("ink",{{4,11},{7,4},{13,1},{21,1},{27,5},{29,11},{26,13},{5,13}})
  poly("steel",{{7,9},{9,5},{14,3},{21,3},{25,6},{27,10},{24,11},{7,11}})
  rect("gold",13,4,8,2); rect("ink",3,10,26,4); rect("bronze",7,10,19,1)
  poly("ink",{{7,12},{25,12},{28,16},{27,22},{23,25},{9,24},{5,21},{5,16}})
  poly("shade",{{9,14},{24,14},{26,17},{25,21},{22,23},{10,22},{7,20},{7,16}})
  rect("ink",6,15,10,6); rect("ink",17,15,10,6); rect("amber",8,16,7,4); rect("gold",19,16,7,4)
  rect("maroon",9,17,3,2); rect("copper",20,17,3,2); rect("ink",10,17,1,2); rect("ink",21,17,1,2)
  rect("light",8,16,3,1); rect("light",19,16,3,1); rect("ink",15,16,3,3)
  poly("ink",{{8,20},{12,20},{16,22},{19,21},{24,20},{26,21},{23,23},{19,23},{16,24},{12,23},{8,22}})
  rect("ink",13,23,9,3); rect("maroon",15,24,5,1); rect("ivory",15,23,5,1)
  poly("ivory",{{12,24},{20,24},{21,28},{10,28}})
  poly("maroon",{{15,24},{18,24},{19,28},{14,28}})
  assert(im:saveAs(out.."/pendergast-hud.png"))
  W,H=144,120
end
writePortrait()

local function upscale(src,scale)
  local dst=Image(src.width*scale,src.height*scale)
  for y=0,src.height-1 do for x=0,src.width-1 do
    local color=src:getPixel(x,y)
    for yy=0,scale-1 do for xx=0,scale-1 do dst:drawPixel(x*scale+xx,y*scale+yy,color) end end
  end end
  return dst
end
assert(upscale(sheet,3):saveAs(preview.."/pendergast-atlas-3x.png"))
assert(upscale(flat[5],6):saveAs(preview.."/pendergast-swing-windup-6x.png"))
assert(upscale(flat[8],6):saveAs(preview.."/pendergast-swing-contact-6x.png"))
assert(upscale(flat[11],6):saveAs(preview.."/pendergast-stagger-6x.png"))
assert(upscale(flat[17],6):saveAs(preview.."/pendergast-deploy-6x.png"))
assert(upscale(flat[21],6):saveAs(preview.."/pendergast-magnet-6x.png"))
assert(upscale(flat[24],6):saveAs(preview.."/pendergast-fire-6x.png"))
assert(upscale(flat[29],6):saveAs(preview.."/pendergast-rotate-brace-6x.png"))
assert(upscale(flat[32],6):saveAs(preview.."/pendergast-hurt-6x.png"))
assert(upscale(flat[39],6):saveAs(preview.."/pendergast-defeat-final-6x.png"))

-- Comparação de escala: poses ociosas nativas, ampliadas por nearest-neighbour 3x.
local sup=Image{fromFile=supervisorPath}
local reg=Image{fromFile=regentPath}
local comp=Image(1440,420)
local bg=pc.rgba(16,19,28,255)
for y=0,comp.height-1 do for x=0,comp.width-1 do comp:drawPixel(x,y,bg) end end
local function blit3(src,sx,sy,w,h,dx0,dy0)
  for y=0,h-1 do for x=0,w-1 do
    local color=src:getPixel(sx+x,sy+y)
    for yy=0,2 do for xx=0,2 do
      if pc.rgbaA(color)>0 then comp:drawPixel(dx0+x*3+xx,dy0+y*3+yy,color) end
    end end
  end end
end
blit3(flat[1],0,0,144,120,24,42)
blit3(sup,0,0,96,96,504,114)
blit3(reg,0,0,96,96,1008,114)
assert(comp:saveAs(preview.."/bosses-comparison-3x.png"))

local json=assert(io.open(out.."/pendergast.json","w"))
json:write('{\n  "texture": "pendergast.png",\n  "frame_width": 144,\n  "frame_height": 120,\n  "columns": 13,\n  "rows": 3,\n  "frame_count": 39,\n  "index_base": 0,\n  "animations": {\n')
for i,a in ipairs(ranges) do
  json:write('    "'..a.name..'": {"frames": ['..a.start..','..a.finish..'], "fps_suggested": '..a.fps..', "durations_ms": [')
  for j,d in ipairs(a.durations) do json:write((j>1 and ", " or "")..d) end
  json:write(']}'..(i<#ranges and ',' or '')..'\n')
end
json:write('  },\n  "portraits": {"dialogue": {"file": "pendergast-portrait.png", "width": 48, "height": 48}, "hud": {"file": "pendergast-hud.png", "width": 32, "height": 28}},\n  "palette": [')
local palette={}
for _,name in ipairs({"ink","shadow","steel","gray","shade","ivory","light","rust","copper","bronze","gold","maroon","red","coral","heat","amber","teal","cyan","mint"}) do
  local v=hex[name]; palette[#palette+1]=string.format('"#%06X"',v)
end
json:write(table.concat(palette,", ")..']\n}\n')
json:close()

print("Pendergast iteration 2 exported: 39 frames at 144x120, nine tagged animations, 48x48 portrait and 32x28 HUD crop.")
