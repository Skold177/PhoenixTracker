-- Shared look for every PhoenixTracker tab: the themes, and the helpers every tab draws with.
-- Tabs read colours from ui.COLOR by name. A theme refills that table in place, so a tab never
-- needs to know which theme is showing.
require('common');

local art      = require('art');
local chat     = require('chat');
local gamefont = require('gamefont');
local imgui    = require('imgui');

local ui = {};

ui.PADDING    = 12;
ui.BASE_WIDTH = 360;
ui.JST_OFFSET = 9 * 3600;

function ui.rgb(hex, alpha)
    return {
        tonumber(hex:sub(1, 2), 16) / 255,
        tonumber(hex:sub(3, 4), 16) / 255,
        tonumber(hex:sub(5, 6), 16) / 255,
        alpha or 1.0,
    };
end

local rgb = ui.rgb;

ui.THEMES = {
    phoenix = {
        label  = 'Phoenix',
        style  = { window = 8, frame = 4 },
        colors = {
            abyss     = rgb('180e0e'),
            surface1  = rgb('291c1c'),
            surface2  = rgb('321f1f'),
            border    = rgb('d2abab', 0.20),
            subtle    = rgb('d2abab', 0.12),
            text      = rgb('fff8f8'),
            secondary = rgb('eae1e1'),
            peach     = rgb('d2abab'),
            muted     = rgb('8a6b6b'),
            faint     = rgb('5a4545'),
            royal     = rgb('c55151'),
            tint      = rgb('c55151', 0.30),
            hover     = rgb('d45e5e'),
            ember     = rgb('ff8d79'),
            danger    = rgb('e04040'),
            gold      = rgb('c5a131'),
            success   = rgb('63ba8a'),
            rule      = rgb('c55151'),
            outline   = rgb('0d0707', 0.85),
            clear     = { 0, 0, 0, 0 },
        },
    },
    -- Dark grey with a blue accent, for anyone who'd rather not have red on red.
    neutral = {
        label  = 'Neutral',
        style  = { window = 8, frame = 4 },
        colors = {
            abyss     = rgb('16171b'),
            surface1  = rgb('222329'),
            surface2  = rgb('2c2e35'),
            border    = rgb('c8ccd6', 0.18),
            subtle    = rgb('c8ccd6', 0.10),
            text      = rgb('f2f3f5'),
            secondary = rgb('d9dbe0'),
            peach     = rgb('a9c4f5'),
            muted     = rgb('8b8f99'),
            faint     = rgb('5b5e66'),
            royal     = rgb('3f6fb8'),
            tint      = rgb('3f6fb8', 0.30),
            hover     = rgb('4c7ec9'),
            ember     = rgb('f2b366'),
            danger    = rgb('e05a5a'),
            gold      = rgb('d4b44a'),
            success   = rgb('63ba8a'),
            rule      = rgb('3f6fb8'),
            outline   = rgb('08090b', 0.85),
            clear     = { 0, 0, 0, 0 },
        },
    },
    classic = {
        label  = 'Classic',
        style  = { window = 0, frame = 2 },
        colors = {
            abyss     = rgb('0a1530'),
            surface1  = rgb('13244a'),
            surface2  = rgb('1d3463'),
            border    = rgb('8e8158', 0.45),
            subtle    = rgb('8e8158', 0.20),
            text      = rgb('f4f6fa'),
            secondary = rgb('dfe3ea'),
            peach     = rgb('e2c27e'),
            muted     = rgb('9ea8b8'),
            faint     = rgb('5f6b82'),
            royal     = rgb('35599e'),
            tint      = rgb('8fb4ff', 0.18),
            hover     = rgb('4670b8'),
            ember     = rgb('e9c46a'),
            danger    = rgb('f05a4a'),
            gold      = rgb('e2c27e'),
            success   = rgb('7ed6a0'),
            rule      = rgb('8e8158'),
            outline   = rgb('05070d', 0.85),
            clear     = { 0, 0, 0, 0 },
        },
    },
};

local GAME_STYLE = { window = 0, frame = 2 };

-- The game's own window styles. file is the style's number in ROM/0, which holds its textures.
local function game_theme(label, file, colors)
    local merged = {
        ember   = rgb('f2c66d'),
        danger  = rgb('f05a4a'),
        gold    = rgb('f2d27a'),
        success = rgb('7ed98a'),
        outline = rgb('05050d', 0.85),
        clear   = { 0, 0, 0, 0 },
    };
    for key, value in pairs(colors) do
        merged[key] = value;
    end
    return { label = label, file = file, style = GAME_STYLE, colors = merged };
end

ui.THEMES.lines = game_theme('Lines', 14, {
    abyss = rgb('17143a'), surface1 = rgb('1f1b4a'), surface2 = rgb('29245e'),
    border = rgb('c9c6ee', 0.35), subtle = rgb('c9c6ee', 0.15),
    text = rgb('f7f7ff'), secondary = rgb('e4e3f5'), peach = rgb('c8c3ff'), muted = rgb('a5a2c9'), faint = rgb('625f8c'),
    royal = rgb('4a43a6'), tint = rgb('a9a3ff', 0.18), hover = rgb('5a53bd'), rule = rgb('d8d6f2'),
});
ui.THEMES.silver = game_theme('Silver', 15, {
    abyss = rgb('25252f'), surface1 = rgb('30303b'), surface2 = rgb('3b3b48'),
    border = rgb('cfcde6', 0.35), subtle = rgb('cfcde6', 0.15),
    text = rgb('fafafd'), secondary = rgb('e8e8ef'), peach = rgb('d9d6f2'), muted = rgb('aeadc2'), faint = rgb('6c6b7d'),
    royal = rgb('5d5b8a'), tint = rgb('cfcde6', 0.16), hover = rgb('6e6ca0'), rule = rgb('cfcde6'),
});
ui.THEMES.violet = game_theme('Violet', 16, {
    abyss = rgb('170f3c'), surface1 = rgb('20164e'), surface2 = rgb('2a1e63'),
    border = rgb('d8d6f2', 0.35), subtle = rgb('d8d6f2', 0.15),
    text = rgb('f7f5ff'), secondary = rgb('e6e2f7'), peach = rgb('cbbfff'), muted = rgb('a69ecb'), faint = rgb('5f578a'),
    royal = rgb('5038b0'), tint = rgb('b0a0ff', 0.18), hover = rgb('6048c4'), rule = rgb('d8d6f2'),
});
ui.THEMES.stone = game_theme('Stone', 17, {
    abyss = rgb('1c201f'), surface1 = rgb('252a29'), surface2 = rgb('2f3534'),
    border = rgb('cfcde6', 0.30), subtle = rgb('cfcde6', 0.14),
    text = rgb('f5f7f6'), secondary = rgb('e2e6e4'), peach = rgb('d2dcd7'), muted = rgb('a2aaa7'), faint = rgb('5f6764'),
    royal = rgb('4d5e58'), tint = rgb('b8d0c8', 0.16), hover = rgb('5e716a'), rule = rgb('cfcde6'),
});
ui.THEMES.gray = game_theme('Gray', 18, {
    abyss = rgb('262626'), surface1 = rgb('303030'), surface2 = rgb('3a3a3a'),
    border = rgb('e2e2e2', 0.30), subtle = rgb('e2e2e2', 0.14),
    text = rgb('f8f8f8'), secondary = rgb('e6e6e6'), peach = rgb('dcdcdc'), muted = rgb('a8a8a8'), faint = rgb('666666'),
    royal = rgb('585866'), tint = rgb('ffffff', 0.12), hover = rgb('6a6a7a'), rule = rgb('e2e2e2'),
});
ui.THEMES.parchment = game_theme('Parchment', 20, {
    abyss = rgb('4a4230'), surface1 = rgb('554b36'), surface2 = rgb('625740'),
    border = rgb('e6d6a0', 0.40), subtle = rgb('e6d6a0', 0.18),
    text = rgb('fffbf2'), secondary = rgb('f6efdc'), peach = rgb('f6e2a8'), muted = rgb('e3d8bb'), faint = rgb('9c8f6c'),
    royal = rgb('7d6b3c'), tint = rgb('f6e2a8', 0.20), hover = rgb('8f7c49'), rule = rgb('dcc98e'),
    ember = rgb('ffd27a'), danger = rgb('ff6a5a'), gold = rgb('ffd986'), success = rgb('8de09a'), outline = rgb('120d05', 0.90),
});
ui.THEMES.teal = game_theme('Teal', 21, {
    abyss = rgb('0e1e24'), surface1 = rgb('142c35'), surface2 = rgb('1b3944'),
    border = rgb('86d6dc', 0.35), subtle = rgb('86d6dc', 0.15),
    text = rgb('f2fbfc'), secondary = rgb('d9eff1'), peach = rgb('a4e4e8'), muted = rgb('93b9be'), faint = rgb('527378'),
    royal = rgb('2c6f7a'), tint = rgb('86d6dc', 0.18), hover = rgb('378593'), rule = rgb('86d6dc'), outline = rgb('03080a', 0.85),
    success = rgb('9be37a'),
});

ui.THEME_ORDER = T{ 'phoenix', 'neutral', 'classic', 'lines', 'silver', 'violet', 'stone', 'gray', 'parchment', 'teal' };

local CLASSIC_TOP    = rgb('1d3a6e');
local CLASSIC_BOTTOM = rgb('0a1530');
local CLASSIC_TINT   = rgb('c4fbc4');
local CLASSIC_SHADE  = 0.38;
local CLASSIC_TILE   = 256;
local GAME_TILE      = 128;
local GAME_STRIP     = 8;
local GAME_TEXTURE   = 32;
local GAME_GRID      = 4;
local GAME_CORNER    = 24;

ui.COLOR      = T{};
ui.style      = T{};
ui.theme_name = 'phoenix';
ui.framed     = false;   -- Drawn with a game window frame instead of ImGui's own.
ui.alpha      = 1.0;

local COLOR = ui.COLOR;

function ui.use(name)
    local chosen = ui.THEMES[name] and name or 'phoenix';
    ui.theme_name = chosen;
    ui.framed     = chosen == 'classic' or ui.THEMES[chosen].file ~= nil;
    for key, value in pairs(ui.THEMES[chosen].colors) do
        COLOR[key] = value;
    end
    for key, value in pairs(ui.THEMES[chosen].style) do
        ui.style[key] = value;
    end
    return chosen;
end

ui.use('phoenix');

-----------------------------------
-- Messages and time
-----------------------------------
function ui.say(message)
    print(chat.header(addon.name):append(chat.message(message)));
end

function ui.warn(message)
    print(chat.header(addon.name):append(chat.warning(message)));
end

function ui.jst_day()
    return os.date('!%Y-%m-%d', os.time() + ui.JST_OFFSET);
end

function ui.seconds_until_reset()
    return 86400 - ((os.time() + ui.JST_OFFSET) % 86400);
end

function ui.duration(seconds)
    seconds = math.max(0, math.floor(seconds));
    local hours   = math.floor(seconds / 3600);
    local minutes = math.floor((seconds % 3600) / 60);
    if (hours > 0) then
        return ('%dh %02dm'):fmt(hours, minutes);
    end
    return ('%dm %02ds'):fmt(minutes, seconds % 60);
end

-----------------------------------
-- Active time
-----------------------------------
-- A session clock that only runs while you're doing the activity. It starts with an action (a cast,
-- a dig, a gather) and keeps running until ACTIVE_GRACE seconds after the last one ends, so walking
-- off, a town trip or being away doesn't count. An action that never reports its end stops counting
-- after ACTIVE_LONGEST seconds.
ui.ACTIVE_GRACE   = 30;
ui.ACTIVE_LONGEST = 180;

function ui.new_clock()
    return { banked = 0, from = nil, stop_at = nil };
end

-- An action began. now defaults to os.time().
function ui.clock_start(clock, now)
    if (clock.held) then
        return;
    end
    now = now or os.time();
    if (clock.from ~= nil and now >= clock.stop_at) then
        clock.banked = clock.banked + (clock.stop_at - clock.from);
        clock.from   = nil;
    end
    clock.from    = clock.from or now;
    clock.stop_at = now + ui.ACTIVE_LONGEST;
end

-- An action ended. For one with no separate end (a dig, a gather), call it right after clock_start.
function ui.clock_finish(clock, now)
    if (clock.held) then
        return;
    end
    now = now or os.time();
    if (clock.from == nil or now >= clock.stop_at) then
        ui.clock_start(clock, now);
    end
    clock.stop_at = now + ui.ACTIVE_GRACE;
end

-- Seconds of active time so far, and whether the clock is paused.
function ui.clock_seconds(clock, now)
    now = now or os.time();
    if (clock == nil or clock.from == nil) then
        return clock and clock.banked or 0, true;
    end
    return clock.banked + (math.min(now, clock.stop_at) - clock.from), now >= clock.stop_at;
end

-- The Session grid's Active cell: the label (Active, or Paused once you've stopped) and the time.
-- Once the daily limit is reached it just shows the time it took.
function ui.active_cell(clock)
    local seconds, paused = ui.clock_seconds(clock);
    if (seconds <= 0) then
        return 'Active', '-', nil;
    end
    if (clock.held) then
        return 'Active', ui.duration(seconds), nil;
    end
    return paused and 'Paused' or 'Active', ui.duration(seconds), paused and COLOR.gold or nil;
end

-- Holds a session's clocks while held is true (the daily limit is reached, so there's nothing left
-- to do until the reset), and lets them run again once it isn't. Total stops where Active does.
-- The session keeps started (its first action), total (time banked) and clock.
function ui.session_hold(session, held, now)
    now = now or os.time();
    local clock = session.clock;
    if (held and not clock.held) then
        local seconds = ui.clock_seconds(clock, now);
        clock.banked, clock.from, clock.stop_at = seconds, nil, nil;
        clock.held = true;
        if (session.started) then
            session.total   = (session.total or 0) + (now - session.started);
            session.started = nil;
        end
    elseif (not held and clock.held) then
        clock.held      = nil;
        session.started = nil;
    end
end

-- Seconds from the session's first action, stopping at the daily limit.
function ui.session_total(session, now)
    now = now or os.time();
    local total = session.total or 0;
    if (session.started and not session.clock.held) then
        total = total + (now - session.started);
    end
    return total;
end

-----------------------------------
-- Drawing helpers
-----------------------------------
-- Ashita returns an ImVec2 either as a table or as two numbers, depending on the call.
function ui.vec2(a, b)
    if (type(a) == 'table') then
        return a.x or a[1], a.y or a[2];
    end
    -- Style values such as FramePadding arrive as ImGui vector objects with x and y fields.
    if (a ~= nil and type(a) ~= 'number') then
        return a.x, a.y;
    end
    return a, b;
end

-----------------------------------
-- The game's own font
-----------------------------------
-- The game window themes can draw text in the game's own font, which gamefont.lua reads from the
-- player's install: each letter is cut from the font sheet (16 x 16 cells, the outline already drawn in)
-- and drawn at its own width, tinted with the text colour. It's a bitmap that only looks right at its own
-- size, so it's used when the window is at scale 1 and the text is the normal size; anything else uses
-- the normal font with an outline.
ui.FONTS = { 'normal', 'outline', 'game' };

local CELL  = 16;
local GAP   = 1;    -- pixels between letters, as the game spaces its chat
local SPACE = 4;    -- the width of a space

local frame = { scale = 1, base = nil, font = 'normal' };

local function plain(text)
    return type(text) == 'string' and not text:find('[^\32-\126]');
end

-- Call once a frame, before any window is drawn: the window's scale, and one of ui.FONTS.
function ui.begin_frame(scale, font)
    frame.scale = scale;
    frame.font  = font;
    frame.base  = nil;
end

-- Call right after imgui.Begin for each of the addon's windows, before pushing any font, and
-- ui.window_ended before imgui.End. The font size there is the window's own, which is what the game
-- font stands in for. It used to be read before any window began, but other addons can leave ImGui
-- at another size between windows (one did when targeting), and the font flickered between the two.
function ui.window_begun()
    frame.base = imgui.GetFontSize();
end

function ui.window_ended()
    frame.base = nil;
end

-- Only the game window themes draw text in the game's style.
local function outlined()
    return ui.framed and frame.font ~= 'normal';
end

-- The game font, when it should draw text at the current size; otherwise nil.
local function game_font()
    if (not ui.framed or frame.font ~= 'game' or frame.scale ~= 1) then
        return nil;
    end
    -- Inside a window, only at the window's own size: not in text pushed larger, like the daily count.
    -- Outside one (measuring a window before it begins) nothing of ours has been pushed.
    if (frame.base ~= nil and math.abs(imgui.GetFontSize() - frame.base) > 0.01) then
        return nil;
    end
    return gamefont.get();
end

-- The gap only goes between letters, so centred and right-aligned text lands on the exact middle or
-- edge rather than a pixel short of it.
local function game_width(font, text)
    local width = 0;
    local glyph = nil;
    for index = 1, #text do
        glyph = font.glyphs[text:byte(index)];
        width = width + (glyph and (glyph.width + GAP) or SPACE);
    end
    if (glyph) then
        width = width - GAP;
    end
    return width;
end

-- The game font's own dark edge is only a shadow on the right and bottom, so over the lighter art
-- the top and left of each letter faded out. A dark copy one pixel out each way rings every letter.
local RING       = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } };
local RING_ALPHA = 0.9;

-- A dark edge only helps light text. Dark text (a label on a bright banner) is drawn without one,
-- or the letters and their edge run together.
local function wants_edge(color)
    return 0.299 * color[1] + 0.587 * color[2] + 0.114 * color[3] >= 0.45;
end

-- Draws the letters on whole pixels, centred in the line, as the game draws its own.
local function draw_game_text(list, font, x, y, color, text)
    local x0   = math.floor(x + 0.5);
    local y0   = math.floor(y + (imgui.GetTextLineHeight() - CELL) / 2 + 0.5);
    local fill = imgui.GetColorU32(color);
    local dark = imgui.GetColorU32({ 0, 0, 0, RING_ALPHA * (color[4] or 1) });
    -- Every ring first, so one letter's ring never covers the letter before it.
    for pass = wants_edge(color) and 1 or 2, 2 do
        local left = x0;
        for index = 1, #text do
            local code  = text:byte(index);
            local glyph = font.glyphs[code];
            if (glyph) then
                local cell = code - 0x20;
                local u    = (cell % 64) * CELL + glyph.left;
                local v    = math.floor(cell / 64) * CELL;
                local uv0  = { u / font.width, v / font.height };
                local uv1  = { (u + glyph.width) / font.width, (v + CELL) / font.height };
                if (pass == 1) then
                    for _, offset in ipairs(RING) do
                        local ox, oy = left + offset[1], y0 + offset[2];
                        list:AddImage(font.id, { ox, oy }, { ox + glyph.width, oy + CELL }, uv0, uv1, dark);
                    end
                else
                    list:AddImage(font.id, { left, y0 }, { left + glyph.width, y0 + CELL }, uv0, uv1, fill);
                end
                left = left + glyph.width + GAP;
            else
                left = left + SPACE;
            end
        end
    end
end

-- How far the game digits overlap (they lean, and their outlines touch), the room after them, and how
-- far down the line beside them sits so its letters rest on the digits' baseline.
local DIGIT_OVERLAP = 2;
local DIGIT_AFTER   = 6;
local DIGIT_DROP    = 9;

-- Draws a large count: in the game's own italic digits with the game font, else in the given font at
-- twice the size. Leaves the cursor on the same line for what follows it, and returns how far that should
-- move down to sit on the count's baseline, and the count's height.
function ui.big_number(color, text, font, font_size)
    local game    = game_font();
    local numbers = game and game.numbers;
    if (numbers and text:match('^%d+$')) then
        local list   = imgui.GetWindowDrawList();
        local x, y   = ui.vec2(imgui.GetCursorScreenPos());
        local height = numbers.bottom - numbers.top;
        local left   = math.floor(x + 0.5);
        local top    = math.floor(y + 0.5);
        local tint   = imgui.GetColorU32(color);
        for index = 1, #text do
            local box = numbers.digits[text:sub(index, index)];
            list:AddImage(numbers.id, { left, top }, { left + box[2] - box[1], top + height },
                { box[1] / numbers.width, numbers.top / numbers.height }, { box[2] / numbers.width, numbers.bottom / numbers.height }, tint);
            left = left + box[2] - box[1] - DIGIT_OVERLAP;
        end
        imgui.Dummy({ left + DIGIT_OVERLAP - x, height });
        imgui.SameLine(0, DIGIT_AFTER);
        return DIGIT_DROP - (imgui.GetTextLineHeight() - CELL) / 2, height;
    end

    local small = imgui.GetFontSize();
    imgui.PushFont(font, font_size * 2.0);
    local big = imgui.GetFontSize();
    ui.text(color, text);
    imgui.PopFont();
    imgui.SameLine();
    return (big - small) * 0.8, big;
end

function ui.text_width(text)
    local font = plain(text) and game_font();
    if (font) then
        return game_width(font, text);
    end
    local width = imgui.CalcTextSize(text);
    if (type(width) == 'table') then
        return width.x or width[1] or 0;
    end
    return width or 0;
end

-----------------------------------
-- Game-style text
-----------------------------------
-- With the outline or game font, text is drawn the way the game draws its own: eight dark copies
-- one pixel out on every side for the outline, then the text twice, 0.6 pixels apart, for a slightly
-- heavier stroke. It uses the font ImGui already has; nothing is loaded into ImGui's font atlas.
-- The idea comes from Reverie's phoenixchat. Text with characters outside plain ASCII, such as
-- Japanese names, is drawn the normal way.
local OUTLINE = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } };
local aligned_y = nil;

-- Draws text at a screen position: in the game font when it applies, else outlined when the theme
-- asks for it. color is an RGBA table.
function ui.add_text(list, x, y, color, text)
    local game = plain(text) and game_font();
    if (game) then
        draw_game_text(list, game, x, y, color, text);
        return;
    end
    local font  = imgui.GetFont();
    local size  = imgui.GetFontSize();
    local fill  = imgui.GetColorU32(color);
    if (outlined() and wants_edge(color)) then
        local reach = math.max(1, math.floor(size / 24 + 0.5));
        local dark  = imgui.GetColorU32({ 0, 0, 0, color[4] or 1 });
        for _, offset in ipairs(OUTLINE) do
            list:AddText(font, size, { x + offset[1] * reach, y + offset[2] * reach }, dark, text);
        end
        list:AddText(font, size, { x + 0.6, y }, fill, text);
    end
    list:AddText(font, size, { x, y }, fill, text);
end

-- Use in place of imgui.AlignTextToFramePadding, so text on this line lines up with the buttons
-- beside it under every theme.
function ui.align_to_frame()
    imgui.AlignTextToFramePadding();
    local _, y = ui.vec2(imgui.GetCursorScreenPos());
    aligned_y = y;
end

-- Use in place of imgui.TextColored.
function ui.text(color, text)
    if (not outlined() or not plain(text)) then
        imgui.TextColored(color, text);
        return;
    end

    local x, y   = ui.vec2(imgui.GetCursorScreenPos());
    local height = imgui.GetTextLineHeight();
    -- On a line lined up with buttons, text sits down by the frame padding, as ImGui's own does.
    if (aligned_y ~= nil and math.abs(y - aligned_y) < 0.5) then
        local _, pad = ui.vec2(imgui.GetStyle().FramePadding);
        y      = y + pad;
        height = imgui.GetFrameHeight();
    end
    ui.add_text(imgui.GetWindowDrawList(), x, y, color, text);
    imgui.Dummy({ math.max(ui.text_width(text), 1), height });
end

-- Splits text into the lines it takes up in `room` pixels, breaking between words as ImGui does.
local function wrap_lines(text, room)
    local lines = {};
    local line  = '';
    for word in text:gmatch('%S+') do
        local longer = (line == '') and word or (line .. ' ' .. word);
        if (line ~= '' and ui.text_width(longer) > room) then
            lines[#lines + 1] = line;
            line = word;
        else
            line = longer;
        end
    end
    if (line ~= '') then
        lines[#lines + 1] = line;
    end
    return lines;
end

-- Draws lines of text at the cursor and takes up `keep` lines of room (at least as many as drawn).
local function draw_lines(color, lines, keep)
    local x, y   = ui.vec2(imgui.GetCursorScreenPos());
    local height = imgui.GetTextLineHeight();
    local list   = imgui.GetWindowDrawList();
    local widest = 1;
    for index, piece in ipairs(lines) do
        ui.add_text(list, x, y + (index - 1) * height, color, piece);
        widest = math.max(widest, ui.text_width(piece));
    end
    imgui.Dummy({ widest, math.max(1, #lines, keep or 0) * height });
end

-- Text that wraps before wrap_x (in window coordinates, as imgui.PushTextWrapPos takes).
function ui.wrapped(color, text, wrap_x)
    if (not outlined() or not plain(text)) then
        imgui.PushTextWrapPos(wrap_x);
        imgui.TextColored(color, text);
        imgui.PopTextWrapPos();
        return;
    end

    draw_lines(color, wrap_lines(text, wrap_x - imgui.GetCursorPosX()));
end

-- Like ui.wrapped, for a spot whose message changes as you play: it always takes up the room of the
-- tallest message in `alike`, so the auto-sized window keeps its height when the message changes.
function ui.wrapped_steady(color, text, wrap_x, alike)
    local room = wrap_x - imgui.GetCursorPosX();
    local keep = 1;
    for _, other in ipairs(alike) do
        keep = math.max(keep, #wrap_lines(other, room));
    end
    draw_lines(color, wrap_lines(text, room), keep);
end

-- Use in place of imgui.TableHeadersRow. With an outlined font each header keeps ImGui's look and
-- behaviour but its name is drawn in the theme's text. Reads the names given to TableSetupColumn.
function ui.table_headers()
    local count = outlined() and imgui.TableGetColumnCount and imgui.TableGetColumnCount();
    local names = {};
    if (type(count) == 'number') then
        for column = 0, count - 1 do
            local name = imgui.TableGetColumnName(column);
            if (type(name) ~= 'string') then
                count = nil;
                break;
            end
            names[column] = name;
        end
    end
    if (type(count) ~= 'number') then
        imgui.TableHeadersRow();
        return;
    end

    imgui.TableNextRow(ImGuiTableRowFlags_Headers);
    local list = imgui.GetWindowDrawList();
    for column = 0, count - 1 do
        if (imgui.TableSetColumnIndex(column) ~= false) then
            local shown = names[column]:match('^(.-)##') or names[column];
            local x, y  = ui.vec2(imgui.GetCursorScreenPos());
            imgui.PushID(column);
            imgui.TableHeader('##' .. names[column]);
            imgui.PopID();
            if (shown ~= '') then
                ui.add_text(list, x, y, COLOR.text, shown);
            end
        end
    end
end

-- Use in place of imgui.Button for a button whose label is only shown: with an outlined font the
-- label is drawn in the theme's text, centred as ImGui centres it. color is the label's colour, and
-- outlined_color its colour with an outlined font, if different.
function ui.button(label, id, size, color, outlined_color)
    if (outlined() and plain(label)) then
        color = outlined_color or color;
    end
    if (not outlined() or not plain(label)) then
        imgui.PushStyleColor(ImGuiCol_Text, color or COLOR.text);
        local clicked = imgui.Button(label .. '##' .. id, size);
        imgui.PopStyleColor(1);
        return clicked;
    end
    local clicked = imgui.Button('##' .. id, size);
    local x0, y0 = ui.vec2(imgui.GetItemRectMin());
    local x1, y1 = ui.vec2(imgui.GetItemRectMax());
    ui.add_text(imgui.GetWindowDrawList(), (x0 + x1 - ui.text_width(label)) / 2,
        (y0 + y1 - imgui.GetTextLineHeight()) / 2, color or COLOR.text, label);
    return clicked;
end

-- How wide a menu needs to be for these labels, with room for the tick a checked item shows.
function ui.menu_width(labels)
    local widest = 0;
    for _, label in ipairs(labels) do
        widest = math.max(widest, ui.text_width(label));
    end
    return widest + imgui.GetFontSize() + 12;
end

-- Use in place of imgui.MenuItem(label, nil, selected). width is ui.menu_width of the menu's labels,
-- so every item's highlight spans the menu. With an outlined font the label and the tick are drawn
-- in the theme's style.
function ui.menu_item(label, selected, width)
    if (not outlined() or not plain(label)) then
        return imgui.MenuItem(label, nil, selected);
    end
    local x, y    = ui.vec2(imgui.GetCursorScreenPos());
    local clicked = imgui.Selectable('##menu_' .. label, false, 0, { width, 0 });
    local list    = imgui.GetWindowDrawList();
    ui.add_text(list, x, y, COLOR.text, label);
    if (selected) then
        -- A tick at the right of the item, as ImGui puts it, with a dark copy underneath like the text.
        local size   = imgui.GetFontSize() * 0.75;
        local left   = x + width - size - 2;
        local top    = y + (imgui.GetTextLineHeight() - size) / 2;
        local points = { { left + size * 0.15, top + size * 0.5 }, { left + size * 0.4, top + size * 0.78 }, { left + size * 0.88, top + size * 0.2 } };
        for pass, colour in ipairs({ { 0, 0, 0, 0.9 }, COLOR.text }) do
            local thickness = (pass == 1) and 4 or 2;
            local packed    = imgui.GetColorU32(colour);
            list:AddLine(points[1], points[2], packed, thickness);
            list:AddLine(points[2], points[3], packed, thickness);
        end
    end
    return clicked;
end

-- Use in place of imgui.SliderFloat: with an outlined font the value is drawn in the theme's text.
function ui.slider(id, buffer, low, high, format, flags)
    if (not outlined()) then
        return imgui.SliderFloat(id, buffer, low, high, format, flags);
    end
    local changed = imgui.SliderFloat(id, buffer, low, high, '', flags);
    local value   = format:format(buffer[1]);
    local x0, y0  = ui.vec2(imgui.GetItemRectMin());
    local x1, y1  = ui.vec2(imgui.GetItemRectMax());
    ui.add_text(imgui.GetWindowDrawList(), (x0 + x1 - ui.text_width(value)) / 2,
        (y0 + y1 - imgui.GetTextLineHeight()) / 2, COLOR.text, value);
    return changed;
end

-- Use in place of imgui.CollapsingHeader. With an outlined font ImGui draws the header with its
-- text see-through, so it keeps the same ID (and open or closed state) but shows no label or arrow
-- of its own; the arrow is drawn here the way ImGui draws it, and the label in the theme's text.
function ui.header(label, flags)
    if (not outlined() or not plain(label)) then
        return imgui.CollapsingHeader(label, flags);
    end

    -- Where ImGui puts a framed header's arrow and label: from the cursor (the frame itself reaches a
    -- little further left), inside the frame padding, the label past the arrow.
    local x, y         = ui.vec2(imgui.GetCursorScreenPos());
    local pad_x, pad_y = ui.vec2(imgui.GetStyle().FramePadding);
    local size         = imgui.GetFontSize();
    imgui.PushStyleColor(ImGuiCol_Text, COLOR.clear);
    local open = imgui.CollapsingHeader(label, flags);
    imgui.PopStyleColor(1);

    -- ImGui's arrow: a triangle 0.4 of the font size from the centre of a font-sized square.
    local list   = imgui.GetWindowDrawList();
    local cx, cy = x + pad_x + size * 0.5, y + pad_y + size * 0.5;
    local r      = size * 0.40;
    local fill   = imgui.GetColorU32(COLOR.text);
    if (open) then
        list:AddTriangleFilled({ cx, cy + 0.75 * r }, { cx + 0.866 * r, cy - 0.75 * r }, { cx - 0.866 * r, cy - 0.75 * r }, fill);
    else
        list:AddTriangleFilled({ cx + 0.75 * r, cy }, { cx - 0.75 * r, cy + 0.866 * r }, { cx - 0.75 * r, cy - 0.866 * r }, fill);
    end
    ui.add_text(list, x + size + pad_x * 3, y + pad_y, COLOR.text, label);
    return open;
end

-- Use in place of imgui.Checkbox. tip shows while the mouse is over the box or its label.
function ui.checkbox(label, id, value, tip)
    local styled  = outlined() and plain(label);
    local clicked = imgui.Checkbox(('%s##%s'):fmt(styled and '' or label, id), value);
    local hovered = imgui.IsItemHovered();
    if (styled) then
        imgui.SameLine(0, 4);
        ui.align_to_frame();
        ui.text(COLOR.text, label);
        hovered = hovered or imgui.IsItemHovered();
    end
    if (hovered) then
        imgui.SetTooltip(tip);
    end
    return clicked;
end

function ui.right_text(width, color, text)
    imgui.SameLine(ui.PADDING + width - ui.text_width(text));
    ui.text(color, text);
end

function ui.stat_cell(label, value, color)
    imgui.TableNextColumn();
    ui.text(COLOR.muted, label);
    ui.text(color or COLOR.text, value);
end

function ui.toggle_button(label, on, width)
    imgui.PushStyleColor(ImGuiCol_Button, on and COLOR.royal or COLOR.surface2);
    imgui.PushStyleColor(ImGuiCol_ButtonHovered, on and COLOR.hover or COLOR.tint);
    imgui.PushStyleColor(ImGuiCol_ButtonActive, COLOR.royal);
    imgui.PushStyleColor(ImGuiCol_Text, on and COLOR.text or COLOR.muted);
    local shown = label:match('^(.-)##') or label;
    if (not outlined() or shown == '' or not plain(shown)) then
        local clicked = imgui.Button(label, { width, 0 });
        imgui.PopStyleColor(4);
        return clicked;
    end

    -- The button draws no label of its own; the outlined one goes in its centre.
    local clicked = imgui.Button('##' .. label, { width, 0 });
    imgui.PopStyleColor(4);
    local x0, y0 = ui.vec2(imgui.GetItemRectMin());
    local x1, y1 = ui.vec2(imgui.GetItemRectMax());
    local x = (x0 + x1 - ui.text_width(shown)) / 2;
    local y = (y0 + y1 - imgui.GetTextLineHeight()) / 2;
    ui.add_text(imgui.GetWindowDrawList(), x, y, on and COLOR.text or COLOR.muted, shown);
    return clicked;
end

-- A progress bar for a value only known as a range: solid up to lo, faint from lo to hi.
function ui.range_bar(width, height, lo, hi, color)
    local x, y = ui.vec2(imgui.GetCursorScreenPos());
    local list = imgui.GetWindowDrawList();
    local faint = { color[1], color[2], color[3], 0.35 };
    lo = math.max(0, math.min(1, lo));
    hi = math.max(lo, math.min(1, hi));
    list:AddRectFilled({ x, y }, { x + width, y + height }, imgui.GetColorU32(COLOR.surface2), 4.0);
    if (hi > lo) then
        list:AddRectFilled({ x + width * lo, y }, { x + width * hi, y + height }, imgui.GetColorU32(faint), 0.0);
    end
    if (lo > 0) then
        list:AddRectFilled({ x, y }, { x + width * lo, y + height }, imgui.GetColorU32(color), 4.0);
    end
    imgui.Dummy({ width, height });
end

function ui.window_flags(locked)
    local flags = bit.bor(ImGuiWindowFlags_AlwaysAutoResize, ImGuiWindowFlags_NoCollapse);
    if (locked) then
        flags = bit.bor(flags, ImGuiWindowFlags_NoMove);
    end
    return flags;
end

-- Returns how many colours and style vars were pushed, for the matching pops.
function ui.push_theme(alpha)
    local window = { COLOR.abyss[1], COLOR.abyss[2], COLOR.abyss[3], alpha };
    if (ui.framed) then
        window = COLOR.clear;
    end
    ui.alpha = alpha;
    local colors = {
        { ImGuiCol_WindowBg,          window         },
        { ImGuiCol_TitleBg,           COLOR.surface1 },
        { ImGuiCol_TitleBgActive,     COLOR.surface2 },
        { ImGuiCol_TitleBgCollapsed,  COLOR.surface1 },
        { ImGuiCol_Border,            COLOR.border   },
        { ImGuiCol_Separator,         COLOR.border   },
        { ImGuiCol_Text,              COLOR.text     },
        { ImGuiCol_TextDisabled,      COLOR.muted    },
        { ImGuiCol_FrameBg,           COLOR.surface2 },
        { ImGuiCol_FrameBgHovered,    COLOR.tint     },
        { ImGuiCol_FrameBgActive,     COLOR.surface2 },
        { ImGuiCol_SliderGrab,        COLOR.royal    },
        { ImGuiCol_SliderGrabActive,  COLOR.hover    },
        { ImGuiCol_PlotHistogram,     COLOR.royal    },
        { ImGuiCol_Header,            COLOR.surface2 },
        { ImGuiCol_HeaderHovered,     COLOR.tint     },
        { ImGuiCol_HeaderActive,      COLOR.royal    },
        { ImGuiCol_TableHeaderBg,     COLOR.surface2 },
        { ImGuiCol_TableBorderLight,  COLOR.subtle   },
        { ImGuiCol_TableBorderStrong, COLOR.border   },
        { ImGuiCol_TableRowBg,        COLOR.clear    },
        { ImGuiCol_TableRowBgAlt,     COLOR.surface1 },
        { ImGuiCol_PopupBg,           COLOR.surface1 },
        { ImGuiCol_CheckMark,         COLOR.royal    },
        { ImGuiCol_Button,            COLOR.royal    },
        { ImGuiCol_ButtonHovered,     COLOR.hover    },
        { ImGuiCol_ButtonActive,      COLOR.royal    },
        { ImGuiCol_ScrollbarBg,       COLOR.abyss    },
        { ImGuiCol_ScrollbarGrab,     COLOR.surface2 },
        { ImGuiCol_ResizeGrip,        COLOR.clear    },
    };
    for _, color in ipairs(colors) do
        imgui.PushStyleColor(color[1], color[2]);
    end

    imgui.PushStyleVar(ImGuiStyleVar_WindowRounding, ui.style.window);
    imgui.PushStyleVar(ImGuiStyleVar_FrameRounding, ui.style.frame);
    imgui.PushStyleVar(ImGuiStyleVar_WindowPadding, { ui.PADDING, 10 });
    imgui.PushStyleVar(ImGuiStyleVar_ItemSpacing, { 8, 5 });
    imgui.PushStyleVar(ImGuiStyleVar_CellPadding, { 4, 3 });
    if (not ui.framed) then
        return #colors, 5;
    end
    imgui.PushStyleVar(ImGuiStyleVar_WindowBorderSize, 0);
    return #colors, 6;
end

local function outlined_text(draw, x, y, text)
    if (outlined()) then
        ui.add_text(draw, x, y, COLOR.text, text);
        return;
    end
    local outline = imgui.GetColorU32(COLOR.outline);
    for _, offset in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
        draw:AddText({ x + offset[1], y + offset[2] }, outline, text);
    end
    draw:AddText({ x, y }, imgui.GetColorU32(COLOR.text), text);
end

local function vertex(color, alpha)
    return { math.min(1, color[1]), math.min(1, color[2]), math.min(1, color[3]), math.min(1, color[4] * 2) * alpha };
end

local function mix(a, b, t)
    return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, a[4] + (b[4] - a[4]) * t };
end

local function game_window(draw, x, y, w, h, scale, title)
    local alpha     = ui.alpha;
    local art_style = art.style(ui.THEMES[ui.theme_name].file);
    local corner    = math.max(1, math.min(GAME_CORNER * scale, math.floor(w / 2), math.floor(h / 2)));
    local top_line  = math.floor(2 * scale + 0.5);

    if (not art_style) then
        local top    = imgui.GetColorU32({ COLOR.surface2[1], COLOR.surface2[2], COLOR.surface2[3], alpha });
        local bottom = imgui.GetColorU32({ COLOR.abyss[1], COLOR.abyss[2], COLOR.abyss[3], alpha });
        draw:AddRectFilledMultiColor({ x, y }, { x + w, y + h }, top, top, bottom, bottom);
        draw:AddRect({ x, y }, { x + w, y + h }, imgui.GetColorU32(COLOR.rule), 0, 0, math.max(1, math.floor(scale + 0.5)));
    else
        local tile  = GAME_TILE * scale;
        local strip = GAME_STRIP * scale;
        local span  = GAME_STRIP / GAME_TILE;
        for _, part in ipairs(art_style.parts) do
            if (part.name == 'newtex') then
                draw:PushClipRect({ x, y }, { x + w, y + h }, true);
                for row = 0, math.ceil(h / strip) - 1 do
                    local sy    = y + row * strip;
                    local color = imgui.GetColorU32(vertex(mix(part.colors[1], part.colors[3], math.min(1, (row + 0.5) * strip / h)), alpha));
                    local v0    = (row % (GAME_TILE / GAME_STRIP)) * span;
                    for tx = x, x + w - 1, tile do
                        draw:AddImage(art_style.background, { tx, sy }, { tx + tile, sy + strip }, { 0, v0 }, { 1, v0 + span }, color);
                    end
                end
                draw:PopClipRect();
                break;
            end
        end

        for _, part in ipairs(art_style.parts) do
            if (part.name == 'corner') then
                local cx   = part.right and (x + w - corner) or x;
                local cy   = part.bottom and (y + h - corner) or y;
                local u0   = part.right and (8 / GAME_TEXTURE) or 0;
                local v0   = part.bottom and (8 / GAME_TEXTURE) or 0;
                local cell = corner / GAME_GRID;
                local uv   = GAME_CORNER / GAME_TEXTURE / GAME_GRID;
                for gy = 0, GAME_GRID - 1 do
                    for gx = 0, GAME_GRID - 1 do
                        local fx, fy = (gx + 0.5) / GAME_GRID, (gy + 0.5) / GAME_GRID;
                        local color  = mix(mix(part.colors[1], part.colors[2], fx), mix(part.colors[3], part.colors[4], fx), fy);
                        draw:AddImage(art_style.corner, { cx + gx * cell, cy + gy * cell }, { cx + (gx + 1) * cell, cy + (gy + 1) * cell },
                            { u0 + gx * uv, v0 + gy * uv }, { u0 + (gx + 1) * uv, v0 + (gy + 1) * uv }, imgui.GetColorU32(vertex(color, alpha)));
                    end
                end
            elseif (part.name == 'hfr1' or part.name == 'vfr1') then
                local band    = part.name == 'hfr1' and part.height or part.width;
                local average = mix(mix(part.colors[1], part.colors[2], 0.5), mix(part.colors[3], part.colors[4], 0.5), 0.5);
                local color   = imgui.GetColorU32(vertex(average, alpha));
                local far     = (part.name == 'hfr1' and part.bottom) or (part.name == 'vfr1' and part.right);
                local t0      = far and ((GAME_TEXTURE - band) / GAME_TEXTURE) or 0;
                local t1      = t0 + band / GAME_TEXTURE;
                local length  = GAME_TEXTURE * scale;
                if (part.name == 'hfr1') then
                    local by   = far and (y + h - band * scale) or y;
                    local stop = x + w - corner;
                    for sx = x + corner, stop - 1, length do
                        local ex = math.min(stop, sx + length);
                        draw:AddImage(art_style.edge, { sx, by }, { ex, by + band * scale }, { 0, t0 }, { (ex - sx) / length, t1 }, color);
                    end
                else
                    local bx   = far and (x + w - band * scale) or x;
                    local stop = y + h - corner;
                    for sy = y + corner, stop - 1, length do
                        local ey = math.min(stop, sy + length);
                        draw:AddImage(art_style.side, { bx, sy }, { bx + band * scale, ey }, { t0, 0 }, { t1, (ey - sy) / length }, color);
                    end
                end
            end
        end
    end

    if (not title) then
        return 0;
    end
    local size = imgui.GetFontSize();
    outlined_text(draw, math.floor(x + (w - ui.text_width(title)) / 2), math.floor(y + top_line - size / 2), title);
    return top_line + size / 2 + 3;
end

local function classic_window(draw, x, y, w, h, scale, title)
    local alpha  = ui.alpha;
    local inset  = math.floor(3 * scale + 0.5);
    local line   = math.max(1, math.floor(scale + 0.5));
    local square = math.floor(3 * scale + 0.5);
    local x0, y0 = x + inset, y + inset;
    local x1, y1 = x + w - inset, y + h - inset;
    local id     = art.window();

    if (id) then
        local tile = math.floor(CLASSIC_TILE * scale);
        local tint = imgui.GetColorU32({ CLASSIC_TINT[1], CLASSIC_TINT[2], CLASSIC_TINT[3], alpha });
        draw:PushClipRect({ x0, y0 }, { x1, y1 }, true);
        for ty = y0, y1, tile do
            for tx = x0, x1, tile do
                draw:AddImage(id, { tx, ty }, { tx + tile, ty + tile }, { 0, 0 }, { 1, 1 }, tint);
            end
        end
        draw:PopClipRect();
        local clear = imgui.GetColorU32(COLOR.clear);
        local dark  = imgui.GetColorU32({ 0, 0, 0, CLASSIC_SHADE * alpha });
        draw:AddRectFilledMultiColor({ x0, y0 }, { x1, y1 }, clear, clear, dark, dark);
    else
        local top    = imgui.GetColorU32({ CLASSIC_TOP[1], CLASSIC_TOP[2], CLASSIC_TOP[3], alpha });
        local bottom = imgui.GetColorU32({ CLASSIC_BOTTOM[1], CLASSIC_BOTTOM[2], CLASSIC_BOTTOM[3], alpha });
        draw:AddRectFilledMultiColor({ x0, y0 }, { x1, y1 }, top, top, bottom, bottom);
    end

    local rule   = imgui.GetColorU32(COLOR.rule);
    local side   = imgui.GetColorU32({ COLOR.rule[1], COLOR.rule[2], COLOR.rule[3], 0.4 });
    local shadow = imgui.GetColorU32({ 0, 0, 0, 0.45 * alpha });
    local fill   = imgui.GetColorU32({ CLASSIC_BOTTOM[1], CLASSIC_BOTTOM[2], CLASSIC_BOTTOM[3], alpha });
    draw:AddRectFilled({ x0, y0 + line }, { x1, y0 + 2 * line }, shadow);
    draw:AddRectFilled({ x0, y1 }, { x1, y1 + line }, shadow);
    draw:AddRectFilled({ x0, y0 }, { x1, y0 + line }, rule);
    draw:AddRectFilled({ x0, y1 - line }, { x1, y1 }, rule);
    draw:AddRectFilled({ x0, y0 }, { x0 + line, y1 }, side);
    draw:AddRectFilled({ x1 - line, y0 }, { x1, y1 }, side);
    for _, corner in ipairs({ { x0, y0 }, { x1, y0 }, { x0, y1 }, { x1, y1 } }) do
        local cx, cy = math.floor(corner[1]), math.floor(corner[2]);
        draw:AddRectFilled({ cx - square, cy - square }, { cx + square, cy + square }, fill);
        draw:AddRect({ cx - square, cy - square }, { cx + square, cy + square }, rule, 0, 0, line);
    end

    if (not title) then
        return 0;
    end
    local size = imgui.GetFontSize();
    outlined_text(draw, math.floor(x + (w - ui.text_width(title)) / 2), math.floor(y0 + line / 2 - size / 2), title);
    return inset + size / 2 + 3;
end

-- Draws the window's background and frame for the game window themes, with the title on the top edge.
function ui.decorate(scale, title)
    if (not ui.framed) then
        return;
    end
    local x, y          = ui.vec2(imgui.GetWindowPos());
    local w, h          = ui.vec2(imgui.GetWindowSize());
    local draw          = imgui.GetWindowDrawList();
    local display       = imgui.GetIO().DisplaySize;
    local left, top     = math.max(0, x - 8 * scale), math.max(0, y - imgui.GetFontSize());
    local right, bottom = math.min(display.x, x + w + 8 * scale), math.min(display.y, y + h + 8 * scale);
    if (right <= left or bottom <= top) then
        return;
    end

    local frame = ui.theme_name == 'classic' and classic_window or game_window;
    draw:PushClipRect({ left, top }, { right, bottom }, false);
    local below = frame(draw, x, y, w, h, scale, title);
    draw:PopClipRect();
    if (below > imgui.GetCursorPosY()) then
        imgui.SetCursorPosY(math.ceil(below));
    end
end

-----------------------------------
-- Game memory
-----------------------------------
-- The client's current weather, so a tab knows it before the next zone or weather packet arrives.
-- Returns nil if it can't be found in this version of the game client.
local weather_address;

function ui.weather()
    if (not weather_address) then
        local found = ashita.memory.find('FFXiMain.dll', 0, '66A1????????663D????72', 0, 0);
        weather_address = (found and found ~= 0) and ashita.memory.read_uint32(found + 0x02) or 0;
    end
    if (weather_address == 0) then
        return nil;
    end
    return ashita.memory.read_uint8(weather_address);
end

-----------------------------------
-- Packet helpers
-----------------------------------
function ui.u16(data, offset)
    local low, high = data:byte(offset + 1, offset + 2);
    return (low or 0) + (high or 0) * 256;
end

function ui.u32(data, offset)
    return ui.u16(data, offset) + ui.u16(data, offset + 2) * 65536;
end

-- Saved daily data lives beside Ashita's own settings for the addon.
function ui.data_folder(addon_name)
    return ('%s\\config\\addons\\%s\\'):fmt(AshitaCore:GetInstallPath(), addon_name or addon.name);
end

-- addon_name reads another addon's saved data, for picking up counts from the standalone versions.
function ui.read_data(name, addon_name)
    local chunk = loadfile(ui.data_folder(addon_name) .. name);
    if (not chunk) then
        return T{};
    end
    local ok, data = pcall(chunk);
    if (not ok or type(data) ~= 'table') then
        return T{};
    end
    return data;
end

-- Keep the shared fishing count when moving from PhoenixFishTrack. Ashita's settings
-- identity is available before the party memory updates during a character switch.
function ui.migrate_fishing_account(current, name, server_id)
    if (current.fish_account_migrated or not name or name == '' or not server_id or server_id == 0) then
        return false;
    end

    local legacy = ui.read_data(('%s_%d\\settings.lua'):fmt(name, server_id), 'phoenixfishtrack');
    if (current.account == '' and type(legacy.account) == 'string') then
        current.account = legacy.account;
    end
    current.fish_account_migrated = true;
    return true;
end

function ui.write_data(name, body)
    local folder = ui.data_folder();
    if (not ashita.fs.exists(folder)) then
        ashita.fs.create_directory(folder);
    end
    local file = io.open(folder .. name, 'w');
    if (not file) then
        return;
    end
    file:write(body);
    file:close();
end

return ui;
