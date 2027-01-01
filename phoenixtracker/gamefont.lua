-- The game's own font, for the game window themes: the letters it uses for chat and its large italic
-- digits, read from the player's own install. Nothing from the game ships with the addon.
require('common');

local art  = require('art');
local chat = require('chat');

local gamefont = {};

-- The font is in the game's main UI file. Each region's client has its own copy; 119/51 is the one the
-- English font mods replace, so it's tried first.
local FONT_FILES  = { '119/51', '118/111', '91/15', '0/1' };
local WINDOW_FILE = 19;

-- The game's text font ('moji') keeps one character in each 16 x 16 cell, 64 cells a row, starting
-- at the space character. Each letter is only as wide as its drawn pixels, which this reads from
-- the DXT3 alpha of the plain ASCII rows: { [code] = { left = first column, width = columns } }.
-- Characters with nothing drawn (the space) are left out.
gamefont.CELL    = 16;
gamefont.PER_ROW = 64;

function gamefont.glyph_widths(texture, first, last)
    if (texture.format ~= 'DXT3') then
        return nil;
    end
    local cell, per_row = gamefont.CELL, gamefont.PER_ROW;
    local blocks_wide   = math.ceil(texture.width / 4);
    local blocks        = texture.blocks;

    -- A DXT3 block is 16 bytes: 8 bytes of alpha, 4 bits a pixel in rows of 4, then the colour.
    local function alpha(x, y)
        local block = math.floor(y / 4) * blocks_wide + math.floor(x / 4);
        local pixel = (y % 4) * 4 + (x % 4);
        local byte  = blocks:byte(block * 16 + math.floor(pixel / 2) + 1) or 0;
        if (pixel % 2 == 0) then
            return byte % 16;
        end
        return math.floor(byte / 16);
    end

    local widths = {};
    for code = first or 0x21, last or 0x7E do
        local index = code - 0x20;
        local cx    = (index % per_row) * cell;
        local cy    = math.floor(index / per_row) * cell;
        local left, right = nil, nil;
        for x = 0, cell - 1 do
            for y = 0, cell - 1 do
                if (alpha(cx + x, cy + y) > 0) then
                    left  = left or x;
                    right = x;
                    break;
                end
            end
        end
        if (left ~= nil) then
            widths[code] = { left = left, width = right - left + 1 };
        end
    end
    return widths;
end

-- The game's large italic digits ('font', 256 x 256, in the same file as moji): the box of each digit
-- in the texture, outline included. Each box holds only its own digit.
gamefont.DIGIT_TOP    = 131;
gamefont.DIGIT_BOTTOM = 154;
gamefont.DIGITS = {
    ['0'] = { 16, 34 }, ['1'] = { 38, 51 }, ['2'] = { 54, 73 }, ['3'] = { 75, 93 }, ['4'] = { 94, 112 },
    ['5'] = { 114, 132 }, ['6'] = { 134, 151 }, ['7'] = { 156, 172 }, ['8'] = { 173, 191 }, ['9'] = { 193, 210 },
};

-- A copy of a DXT3 texture with its alpha doubled. Some of the game's textures count 0x80 as fully
-- opaque, so drawn as they are they come out half see-through.
function gamefont.double_alpha(texture)
    if (texture.format ~= 'DXT3') then
        return nil;
    end
    local doubled = {};
    for value = 0, 255 do
        local low  = math.min(15, (value % 16) * 2);
        local high = math.min(15, math.floor(value / 16) * 2);
        doubled[value] = string.char(high * 16 + low);
    end
    local blocks = texture.blocks;
    local parts  = {};
    for offset = 1, #blocks, 16 do
        parts[#parts + 1] = blocks:sub(offset, offset + 7):gsub('.', function (c) return doubled[c:byte()]; end);
        parts[#parts + 1] = blocks:sub(offset + 8, offset + 15);
    end
    return { width = texture.width, height = texture.height, format = texture.format, blocks = table.concat(parts) };
end

-- A copy of a DXT3 texture with stray black pixels in its outlines made the outline's grey. The
-- digits' outlines are dark grey with black specks the compression left in, which show as dots.
-- Only pixels that are drawn (alpha above 0), near black, and in a block that also holds the grey
-- are changed, so the fills and the see-through parts stay as they are.
local function red(colour)
    return math.floor(bit.rshift(colour, 11) % 32 * 255 / 31);
end

function gamefont.even_outline(texture)
    if (texture.format ~= 'DXT3') then
        return nil;
    end
    local blocks = texture.blocks;
    local parts  = {};
    for offset = 1, #blocks, 16 do
        local block = blocks:sub(offset, offset + 15);
        local c0    = block:byte(9) + block:byte(10) * 256;
        local c1    = block:byte(11) + block:byte(12) * 256;
        local r0, r1 = red(c0), red(c1);
        local shades = { [0] = r0, r1, math.floor((2 * r0 + r1) / 3), math.floor((r0 + 2 * r1) / 3) };
        local grey = nil;
        for index = 0, 3 do
            if (shades[index] >= 25 and shades[index] <= 80 and (grey == nil or shades[index] > shades[grey])) then
                grey = index;
            end
        end
        if (grey ~= nil) then
            local indices = block:byte(13) + block:byte(14) * 256 + block:byte(15) * 65536 + block:byte(16) * 16777216;
            local changed = indices;
            for pixel = 0, 15 do
                local alpha = bit.rshift(block:byte(math.floor(pixel / 2) + 1), (pixel % 2) * 4) % 16;
                local index = bit.rshift(indices, pixel * 2) % 4;
                if (alpha > 0 and shades[index] < 20) then
                    changed = bit.bor(bit.band(changed, bit.bnot(bit.lshift(3, pixel * 2))), bit.lshift(grey, pixel * 2));
                end
            end
            if (changed ~= indices) then
                changed = changed % 4294967296;
                block = block:sub(1, 12) .. string.char(changed % 256, math.floor(changed / 256) % 256,
                    math.floor(changed / 65536) % 256, math.floor(changed / 16777216) % 256);
            end
        end
        parts[#parts + 1] = block;
    end
    return { width = texture.width, height = texture.height, format = texture.format, blocks = table.concat(parts) };
end

-----------------------------------
-- Loading
-----------------------------------
-- The game's folder, taken from where Ashita says ROM/0/19.DAT is.
local function game_folder()
    local path = AshitaCore:GetResourceManager():GetFilePath(WINDOW_FILE);
    return path and path:match('^(.*)[\\/][Rr][Oo][Mm][\\/]0[\\/]19%.[Dd][Aa][Tt]$');
end

-- The large digits, or nil when this install's file doesn't have them where expected. The daily count
-- then uses the normal font.
local function load_numbers(data)
    local sheet = art.image(data, 'font');
    if (not sheet or sheet.format ~= 'DXT3' or sheet.width ~= 256 or sheet.height ~= 256) then
        return nil;
    end
    local id = art.texture(gamefont.double_alpha(gamefont.even_outline(sheet)));
    return id and { id = id, width = sheet.width, height = sheet.height, top = gamefont.DIGIT_TOP, bottom = gamefont.DIGIT_BOTTOM, digits = gamefont.DIGITS };
end

local function load()
    local folder = game_folder();
    if (not folder) then
        return nil, 'the game folder was not found';
    end
    for _, name in ipairs(FONT_FILES) do
        local handle = io.open(('%s/ROM/%s.DAT'):fmt(folder, name), 'rb');
        if (handle) then
            local data = handle:read('*a');
            handle:close();
            local letters = art.image(data, 'moji');
            local glyphs  = letters and gamefont.glyph_widths(letters);
            if (glyphs) then
                local id = art.texture(letters);
                if (not id) then
                    return nil, 'Direct3D could not load the game font';
                end
                return { id = id, width = letters.width, height = letters.height, glyphs = glyphs, numbers = load_numbers(data) };
            end
        end
    end
    return nil, 'the game font was not found';
end

local font = nil;

-- { id, width, height, glyphs, numbers }, where glyphs[code] = { left, width } in the letter's 16 x 16
-- cell, or nil if it can't be used, which is said once in chat. Read the first time it's asked for.
function gamefont.get()
    if (font == nil) then
        local ok, loaded, reason = pcall(load);
        font = ok and loaded or false;
        if (not font) then
            print(chat.header(addon.name):append(chat.warning(('Game font: %s, using the normal font with an outline.'):fmt(ok and reason or tostring(loaded)))));
        end
    end
    return font or nil;
end

return gamefont;
