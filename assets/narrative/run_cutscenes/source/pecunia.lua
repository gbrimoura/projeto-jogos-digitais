-- Pixel art for Prefeito Pecunia, exported with Aseprite in batch mode.
-- Both designs use one locked 19-color palette inspired by Iris's pixel-art finish.
local palette = {
    outline = Color{ r=33, g=27, b=34, a=255 },
    shadow = Color{ r=54, g=34, b=43, a=255 },
    coat_dark = Color{ r=81, g=39, b=56, a=255 },
    coat = Color{ r=116, g=52, b=68, a=255 },
    coat_light = Color{ r=149, g=72, b=83, a=255 },
    coat_highlight = Color{ r=177, g=92, b=89, a=255 },
    vest_dark = Color{ r=111, g=83, b=57, a=255 },
    vest = Color{ r=151, g=121, b=81, a=255 },
    shirt_shadow = Color{ r=177, g=151, b=118, a=255 },
    shirt = Color{ r=219, g=198, b=164, a=255 },
    tie_shadow = Color{ r=157, g=91, b=43, a=255 },
    tie = Color{ r=214, g=151, b=56, a=255 },
    tie_light = Color{ r=238, g=193, b=91, a=255 },
    skin_shadow = Color{ r=132, g=79, b=62, a=255 },
    skin = Color{ r=186, g=128, b=98, a=255 },
    skin_light = Color{ r=215, g=157, b=115, a=255 },
    hair = Color{ r=62, g=62, b=67, a=255 },
    hair_light = Color{ r=111, g=105, b=101, a=255 },
    metal = Color{ r=145, g=153, b=146, a=255 },
}

local function blank_image(width, height)
    local image = Image(width, height)
    local transparent = Color{ r=0, g=0, b=0, a=0 }
    for y = 0, height - 1 do
        for x = 0, width - 1 do
            image:drawPixel(x, y, transparent)
        end
    end
    return image
end

local function pixel(image, x, y, color, scale)
    for py = 0, scale - 1 do
        for px = 0, scale - 1 do
            image:drawPixel(x * scale + px, y * scale + py, color)
        end
    end
end

local function rect(image, x, y, width, height, color, scale)
    for py = y, y + height - 1 do
        for px = x, x + width - 1 do
            pixel(image, px, py, color, scale)
        end
    end
end

local function save_sprite(image, stem, out_dir)
    local sprite = Sprite(image.width, image.height)
    sprite:newCel(sprite.layers[1], 1).image = image
    sprite:saveAs(out_dir .. "/" .. stem .. ".aseprite")
    sprite:saveCopyAs(out_dir .. "/" .. stem .. ".png")
end

local function draw_stage_prefect()
    local image = blank_image(64, 96)
    local s = 2
    local p = palette

    -- Top hat and brass band.
    rect(image, 8, 4, 16, 2, p.outline, s)
    rect(image, 10, 0, 12, 6, p.outline, s)
    rect(image, 11, 1, 10, 4, p.hair, s)
    rect(image, 12, 1, 6, 1, p.hair_light, s)
    rect(image, 11, 4, 10, 1, p.coat_dark, s)
    rect(image, 8, 4, 16, 1, p.hair_light, s)
    rect(image, 12, 4, 9, 1, p.tie, s)
    rect(image, 7, 6, 18, 2, p.outline, s)
    rect(image, 8, 6, 16, 1, p.hair, s)

    -- Hair, face and a neat grey moustache.
    rect(image, 9, 7, 14, 13, p.outline, s)
    rect(image, 10, 8, 12, 10, p.skin, s)
    rect(image, 11, 8, 9, 2, p.skin_light, s)
    rect(image, 10, 10, 2, 7, p.skin_shadow, s)
    rect(image, 20, 11, 2, 6, p.skin_shadow, s)
    rect(image, 8, 9, 2, 6, p.hair, s)
    rect(image, 22, 9, 2, 6, p.hair, s)
    rect(image, 8, 10, 1, 3, p.hair_light, s)
    rect(image, 23, 10, 1, 3, p.hair_light, s)
    rect(image, 12, 12, 2, 1, p.outline, s)
    rect(image, 18, 12, 2, 1, p.outline, s)
    rect(image, 15, 13, 2, 2, p.skin_light, s)
    rect(image, 13, 15, 6, 2, p.hair, s)
    rect(image, 14, 15, 4, 1, p.hair_light, s)
    rect(image, 15, 17, 2, 1, p.skin_shadow, s)

    -- Collar, amber tie, waistcoat and wine-red suit.
    rect(image, 13, 19, 6, 4, p.skin_shadow, s)
    rect(image, 5, 21, 22, 19, p.outline, s)
    rect(image, 7, 22, 18, 16, p.coat, s)
    rect(image, 7, 23, 4, 14, p.coat_dark, s)
    rect(image, 21, 22, 3, 15, p.coat_light, s)
    rect(image, 8, 22, 3, 2, p.coat_light, s)
    rect(image, 23, 23, 2, 4, p.coat_highlight, s)

    -- Sleeves and cuffs.
    rect(image, 5, 23, 4, 13, p.coat_dark, s)
    rect(image, 6, 24, 2, 9, p.coat_light, s)
    rect(image, 23, 23, 4, 13, p.coat_dark, s)
    rect(image, 24, 24, 2, 8, p.coat_light, s)
    rect(image, 5, 35, 4, 2, p.outline, s)
    rect(image, 23, 34, 4, 2, p.outline, s)
    rect(image, 6, 34, 2, 1, p.shirt, s)
    rect(image, 24, 33, 2, 1, p.shirt, s)

    -- Shirt, waistcoat and amber tie.
    rect(image, 12, 22, 8, 14, p.vest_dark, s)
    rect(image, 13, 23, 6, 12, p.vest, s)
    rect(image, 13, 22, 6, 3, p.shirt, s)
    rect(image, 12, 22, 2, 2, p.shirt_shadow, s)
    rect(image, 18, 22, 2, 2, p.shirt, s)
    rect(image, 15, 23, 3, 10, p.tie, s)
    rect(image, 16, 24, 1, 8, p.tie_light, s)
    rect(image, 14, 23, 5, 2, p.tie_shadow, s)
    rect(image, 15, 24, 3, 1, p.tie, s)
    rect(image, 15, 32, 3, 2, p.tie_shadow, s)
    rect(image, 14, 28, 1, 1, p.vest_dark, s)
    rect(image, 19, 28, 1, 1, p.vest_dark, s)

    -- Brass mayoral seal and pocket trim.
    rect(image, 20, 27, 2, 2, p.tie_light, s)
    rect(image, 20, 30, 3, 1, p.coat_highlight, s)

    -- Trousers, polished shoes and highlights.
    rect(image, 9, 38, 6, 7, p.outline, s)
    rect(image, 17, 38, 6, 7, p.outline, s)
    rect(image, 10, 39, 4, 5, p.shadow, s)
    rect(image, 18, 39, 4, 5, p.shadow, s)
    rect(image, 10, 39, 1, 4, p.coat_dark, s)
    rect(image, 18, 39, 1, 4, p.coat_dark, s)
    rect(image, 7, 44, 8, 3, p.outline, s)
    rect(image, 17, 44, 8, 3, p.outline, s)
    rect(image, 8, 44, 6, 1, p.hair_light, s)
    rect(image, 18, 44, 6, 1, p.hair_light, s)
    rect(image, 8, 46, 5, 1, p.metal, s)
    rect(image, 18, 46, 5, 1, p.metal, s)
    return image
end

local function draw_portrait()
    local image = blank_image(48, 48)
    local s = 2
    local p = palette

    -- Hat brim and crown.
    rect(image, 3, 5, 18, 2, p.outline, s)
    rect(image, 5, 1, 14, 5, p.outline, s)
    rect(image, 6, 2, 12, 3, p.hair, s)
    rect(image, 7, 2, 7, 1, p.hair_light, s)
    rect(image, 6, 5, 12, 1, p.coat_dark, s)
    rect(image, 4, 5, 16, 1, p.tie, s)
    rect(image, 4, 7, 16, 1, p.hair, s)

    -- Face, sideburns and moustache.
    rect(image, 6, 7, 12, 10, p.outline, s)
    rect(image, 7, 8, 10, 8, p.skin, s)
    rect(image, 8, 8, 8, 2, p.skin_light, s)
    rect(image, 7, 10, 2, 5, p.skin_shadow, s)
    rect(image, 15, 10, 2, 5, p.skin_shadow, s)
    rect(image, 5, 9, 2, 5, p.hair, s)
    rect(image, 17, 9, 2, 5, p.hair, s)
    rect(image, 9, 11, 2, 1, p.outline, s)
    rect(image, 14, 11, 2, 1, p.outline, s)
    rect(image, 11, 12, 2, 2, p.skin_light, s)
    rect(image, 9, 14, 7, 1, p.hair, s)
    rect(image, 10, 14, 5, 1, p.hair_light, s)

    -- Shoulders, lapels, waistcoat and tie.
    rect(image, 2, 17, 20, 7, p.outline, s)
    rect(image, 3, 18, 18, 6, p.coat, s)
    rect(image, 3, 18, 4, 5, p.coat_dark, s)
    rect(image, 17, 18, 3, 5, p.coat_light, s)
    rect(image, 8, 17, 8, 3, p.shirt, s)
    rect(image, 7, 18, 3, 2, p.shirt_shadow, s)
    rect(image, 14, 18, 3, 2, p.shirt, s)
    rect(image, 9, 19, 7, 5, p.vest_dark, s)
    rect(image, 10, 19, 5, 4, p.vest, s)
    rect(image, 11, 19, 3, 4, p.tie, s)
    rect(image, 12, 20, 1, 3, p.tie_light, s)
    rect(image, 10, 19, 5, 1, p.tie_shadow, s)
    rect(image, 16, 20, 2, 2, p.tie_light, s)
    return image
end

local params = app.params or {}
local out_dir = params.out
if out_dir == nil or out_dir == "" then
    error("Pass --script-param out=<absolute output folder>")
end

save_sprite(draw_stage_prefect(), "pecunia-stage", out_dir)
save_sprite(draw_portrait(), "pecunia-portrait", out_dir)
print("Exported Pecunia body and 48x48 portrait to " .. out_dir)