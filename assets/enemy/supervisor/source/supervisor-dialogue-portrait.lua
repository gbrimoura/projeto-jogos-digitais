local out = assert(app.params.out, "Specify --script-param out=<directory>")
local pc = app.pixelColor

-- Palette sampled from the Supervisor sprite and the factory robots.
local rgb = {
  ink=0x00000D, shadow=0x192031, steel=0x373F4D, gray=0x738291,
  shade=0xCFC3B7, ivory=0xF5E9D8, light=0xFFFCF0,
  rust=0x70432C, copper=0x925A36, bronze=0xB37949, gold=0xF5A84F,
  maroon=0x8B303A, red=0xD94B4B, coral=0xFF7256, heat=0xFE5B01,
  amber=0xFFD277,
}
local colors, allowed = {}, {}
for name, value in pairs(rgb) do
  colors[name] = pc.rgba((value >> 16) & 255, (value >> 8) & 255, value & 255, 255)
  allowed[colors[name]] = true
end

local image = Image(48, 48, ColorMode.RGB)

local function box(color, x, y, w, h)
  assert(x >= 0 and y >= 0 and x+w <= 48 and y+h <= 48, "portrait drawing overflow")
  if w <= 0 or h <= 0 then return end
  for yy=y,y+h-1 do
    for xx=x,x+w-1 do image:drawPixel(xx, yy, colors[color]) end
  end
end

local function polygon(color, points)
  for y=0,47 do
    local crossings = {}
    for index,a in ipairs(points) do
      local b = points[index % #points + 1]
      local cy = y + 0.5
      if (a[2] > cy) ~= (b[2] > cy) then
        crossings[#crossings+1] = a[1] + (b[1]-a[1])*(cy-a[2])/(b[2]-a[2])
      end
    end
    table.sort(crossings)
    for index=1,#crossings,2 do
      local left = math.ceil(crossings[index] - 0.5)
      box(color,left,y,math.ceil(crossings[index+1]-0.5)-left,1)
    end
  end
end

local function disc(color, cx, cy, radius)
  for dy=-radius,radius do
    local dx = math.floor(math.sqrt(radius*radius-dy*dy))
    box(color,cx-dx,cy+dy,dx*2+1,1)
  end
end

local function bolt(x, y)
  box("ink",x-1,y-1,3,3)
  box("gray",x-1,y-1,2,1)
  box("ivory",x,y-1,1,1)
end

-- Hanging carriage and the paired exhaust stacks.
box("ink",16,8,20,6)
box("steel",18,9,16,3)
box("gray",19,9,8,1)
box("ink",18,0,7,13)
box("copper",20,2,4,9)
box("bronze",20,2,2,7)
box("ink",28,0,8,14)
box("steel",30,2,5,10)
box("gray",30,2,2,8)
box("ink",17,0,8,3)
box("gold",19,1,5,1)
box("ink",27,0,10,3)
box("bronze",29,1,7,1)
box("shadow",17,12,21,3)
box("bronze",19,12,17,1)

-- The boiler shell is suspended below the carriage, with the factory robot's angular silhouette.
polygon("ink",{{15,12},{35,12},{40,16},{42,22},{42,34},{38,40},{33,44},{18,44},{12,40},{8,34},{8,21},{11,16}})
polygon("shadow",{{16,14},{34,14},{38,17},{40,22},{40,33},{36,38},{32,42},{19,42},{14,38},{10,33},{10,22},{13,17}})
polygon("steel",{{16,15},{34,15},{37,18},{39,22},{39,31},{35,36},{33,38},{31,30},{17,30},{15,38},{13,36},{11,31},{11,22},{14,18}})
box("copper",16,37,6,4)
box("rust",17,38,4,3)
box("copper",31,37,6,4)
box("rust",32,38,4,3)
box("bronze",21,41,12,2)

-- Side pressure gauge and the exposed handwheel.
disc("ink",10,20,5)
disc("bronze",10,20,4)
disc("ivory",10,20,3)
box("rust",8,22,5,1)
box("red",10,18,1,4)
box("gold",7,17,2,2)
polygon("ink",{{4,26},{7,26},{7,24},{10,24},{10,26},{12,26},{12,28},{14,28},{14,32},{12,32},{12,34},{10,34},{10,36},{7,36},{7,34},{4,34},{4,32},{2,32},{2,28},{4,28}})
polygon("bronze",{{5,27},{7,27},{7,26},{9,26},{9,28},{11,28},{11,29},{12,29},{12,31},{10,31},{10,33},{8,33},{8,34},{6,34},{6,32},{4,32},{4,30},{5,30}})
box("ink",7,28,3,5)
box("gold",8,27,1,7)
box("gold",5,30,7,1)
box("ivory",8,30,1,1)

-- Thick pale visor and dark glass, keeping the single orange pressure eye dominant.
polygon("ink",{{16,13},{33,13},{38,16},{40,20},{39,27},{35,31},{16,31},{12,28},{11,21},{13,16}})
polygon("shade",{{16,15},{33,15},{36,17},{38,21},{37,26},{34,29},{17,29},{14,27},{13,21},{15,17}})
polygon("ivory",{{17,15},{32,15},{36,18},{37,21},{33,19},{30,17},{17,17},{14,20},{15,17}})
box("light",17,15,13,1)
polygon("ink",{{16,21},{34,21},{37,23},{36,27},{33,29},{17,29},{14,27},{14,23}})
box("rust",17,25,2,3)
box("copper",20,24,2,4)
box("bronze",23,23,2,5)
polygon("heat",{{27,23},{29,21},{34,21},{36,23},{36,26},{34,28},{28,28},{26,26}})
box("amber",28,22,5,1)
box("gold",28,23,3,1)
box("ink",33,23,2,4)
box("maroon",29,27,5,1)

-- Lower furnace grille, rivets, and pressure stripe.
box("ink",19,32,15,8)
box("shadow",20,33,13,6)
box("gray",21,33,10,1)
box("steel",21,35,10,1)
box("gray",21,37,10,1)
box("gold",22,40,9,1)
bolt(14,33)
bolt(37,33)
box("maroon",37,25,2,5)
box("red",38,25,1,3)

-- Ensure the file stays strict palette pixel art with binary transparency.
for pixel in image:pixels() do
  local value = pixel()
  assert(pc.rgbaA(value) == 0 or pc.rgbaA(value) == 255, "partial alpha in portrait")
  if pc.rgbaA(value) == 255 then assert(allowed[value], "palette violation") end
end

local sprite = Sprite(48,48,ColorMode.RGB)
sprite.layers[1].name = "Supervisor-Caldeira — retrato"
sprite:newCel(sprite.layers[1],1,image,Point(0,0))
assert(sprite:saveAs(out .. "/supervisor-dialogue-portrait.aseprite"))
assert(image:saveAs(out .. "/supervisor-dialogue-portrait.png"))
