addon.name    = 'phoenixtracker';
addon.author  = 'Skold, Grimwald, Slowed';
addon.version = '2.1.0';
addon.desc    = 'Tracks Phoenix fishing, chocobo digging, harvesting, logging, mining, and excavation.';
addon.link    = 'https://phoenix-xi.com/';

-- One window with a tab per activity. Fishing is Skold's PhoenixFishTrack
-- (github.com/Skold177/PhoenixFishTrack); digging follows the same layout and theme.

require('common');

local imgui      = require('imgui');
local settings   = require('settings');
local ui         = require('ui');
local fishing    = require('fishing');
local digging    = require('digging');
local harvesting = require('harvesting');
local logging    = require('logging');
local mining     = require('mining');
local excavation = require('excavation');

local COLOR         = ui.COLOR;
local PADDING       = ui.PADDING;
local text_width    = ui.text_width;
local toggle_button = ui.toggle_button;
-- Ashita's default font includes FontAwesome; imgui.lua defines the glyph.
local COG           = ICON_FA_GEAR;
local COG_CODEPOINT = 0xF013;

-- Tabs in the rows they appear in. Each one is a module with the same set of functions.
local TAB_ROWS = T{ T{ fishing, digging }, T{ harvesting, logging, mining, excavation } };
local TABS     = T{};
for _, row in ipairs(TAB_ROWS) do
    for _, tab in ipairs(row) do
        TABS:append(tab);
    end
end

local default_settings = T{
    visible     = true,
    locked      = false,
    scale       = 1.0,
    alpha       = 0.94,
    x           = 60,
    y           = 300,
    tab         = 'fish',
    auto_switch = true,
    compact     = false,
    theme       = 'phoenix',
    font        = 'normal',   -- Text in the game window themes, one of ui.FONTS.
};
for _, tab in ipairs(TABS) do
    for key, value in pairs(tab.defaults) do
        default_settings[key] = value;
    end
end

local pt = T{
    place_window   = true,
    reset_position = false,
    show_settings  = false,
    pending        = T{},
    last_pos_save  = 0,
};

-- Shared with every tab.
local ctx = T{ settings = settings.load(default_settings) };
ctx.settings.theme = ui.use(ctx.settings.theme);

local function migrate_settings()
    if (ui.migrate_fishing_account(ctx.settings, settings.name, settings.server_id)) then
        settings.save();
    end
end
migrate_settings();

local function tab_by_key(key)
    for _, tab in ipairs(TABS) do
        if (tab.key == key) then
            return tab;
        end
    end
    return TABS[1];
end

local function active_tab()
    return tab_by_key(ctx.settings.tab);
end

local function select_tab(tab)
    if (ctx.settings.tab ~= tab.key) then
        ctx.settings.tab = tab.key;
        settings.save();
    end
end

local function set_theme(name)
    ctx.settings.theme = ui.use(name);
    settings.save();
end

local function set_font(name)
    ctx.settings.font = name;
    settings.save();
end

local function is_font(name)
    for _, font in ipairs(ui.FONTS) do
        if (font == name) then
            return true;
        end
    end
    return false;
end

local function toggle_compact()
    ctx.settings.compact = not ctx.settings.compact;
    settings.save();
end

-- A tab calls this when you fish, dig or gather, so the window follows what you're doing.
function ctx.activity(tab)
    if (ctx.settings.auto_switch) then
        select_tab(tab);
    end
end

for _, tab in ipairs(TABS) do
    tab.init(ctx);
end

local function player_name()
    local name = AshitaCore:GetMemoryManager():GetParty():GetMemberName(0);
    if (not name or name == '') then
        return nil;
    end
    return name;
end

-----------------------------------
-- Window
-----------------------------------
local function cog_width(scale)
    return text_width(COG) + 12 * scale;
end

-- The cog opens the settings panel with a left click, for controllers and touch screens that
-- can't right-click.
local function draw_cog(scale)
    if (toggle_button('##pt_settings', pt.show_settings, cog_width(scale))) then
        pt.show_settings = not pt.show_settings;
    end

    -- Centred on the glyph's drawn bounds; its advance width leaves it off-centre as a button label.
    local glyph  = imgui.GetFontBaked():FindGlyph(COG_CODEPOINT);
    local x0, y0 = imgui.GetItemRectMin();
    local x1, y1 = imgui.GetItemRectMax();
    local pos    = { (x0 + x1 - glyph.X0 - glyph.X1) / 2, (y0 + y1 - glyph.Y0 - glyph.Y1) / 2 };
    local color  = pt.show_settings and COLOR.text or COLOR.muted;
    ui.add_text(imgui.GetWindowDrawList(), pos[1], pos[2], color, COG);
end

local function draw_header(width, scale, tab)
    local who = player_name() or '';
    if (tab.account() ~= '') then
        who = ('%s  |  %s'):fmt(who, tab.account());
    end
    local day = ('%s JST'):fmt(tab.day());
    local cog = cog_width(scale);

    ui.align_to_frame();
    ui.text(COLOR.peach, who);
    imgui.SameLine(PADDING + width - cog - 8 - text_width(day));
    ui.text(COLOR.muted, day);
    imgui.SameLine(PADDING + width - cog);
    draw_cog(scale);
end

-- Uses the same toggle buttons as the rest of the window rather than an ImGui tab bar, so it matches
-- the theme exactly and works with a left click on a controller.
local function draw_tabs(width, scale)
    -- Filled rows (the cog and the tab buttons) need a wider gap than a text row would to look apart.
    imgui.Dummy({ 0, 6 * scale });
    for _, row in ipairs(TAB_ROWS) do
        -- Each button fits its own label and the row's spare width is shared out equally. Equal
        -- buttons would make the window as wide as four of the longest label.
        local needed = (#row - 1) * 8;
        for _, tab in ipairs(row) do
            needed = needed + text_width(tab.label) + 16;
        end
        local spare = math.max(0, (width - needed) / #row);
        for index, tab in ipairs(row) do
            if (index > 1) then
                imgui.SameLine();
            end
            local button_width = text_width(tab.label) + 16 + spare;
            if (toggle_button(('%s##pt_tab_%s'):fmt(tab.label, tab.key), ctx.settings.tab == tab.key, button_width)) then
                select_tab(tab);
            end
        end
    end
    imgui.Dummy({ 0, 2 * scale });
end

-- Saves once the slider is let go. A live slider applies while dragging; otherwise the value is
-- held until release, so scale doesn't resize the window under the slider mid-drag.
local function setting_slider(id, key, low, high, format, step, width, live)
    imgui.SetNextItemWidth(width);
    local buffer = { pt.pending[key] or ctx.settings[key] };
    if (ui.slider(('##pt_%s_%s'):fmt(id, key), buffer, low, high, format, ImGuiSliderFlags_AlwaysClamp)) then
        local value = math.floor(buffer[1] / step + 0.5) * step;
        if (live) then
            ctx.settings[key] = value;
        else
            pt.pending[key] = value;
        end
    end
    if (imgui.IsItemDeactivatedAfterEdit()) then
        if (pt.pending[key]) then
            ctx.settings[key] = pt.pending[key];
            pt.pending[key]   = nil;
        end
        settings.save();
    end
end

local function menu_slider(label, key, low, high, format, step, live)
    ui.text(COLOR.muted, label);
    setting_slider('menu', key, low, high, format, step, 160, live);
end

-- The label column fits the longest label at the current font, so no label is clipped at small scales.
local function settings_label(label)
    local indent = math.max(text_width('Scale'), text_width('Opacity'), text_width('Theme')) + 8;
    ui.align_to_frame();
    ui.text(COLOR.muted, label);
    imgui.SameLine(PADDING + indent);
    return indent;
end

local function settings_row(label, key, low, high, format, step, width, live)
    local indent = settings_label(label);
    setting_slider('panel', key, low, high, format, step, width - indent, live);
end

local function theme_row(width)
    local indent = settings_label('Theme');
    imgui.SetNextItemWidth(width - indent);
    if (imgui.BeginCombo('##pt_panel_theme', ui.THEMES[ui.theme_name].label)) then
        for _, name in ipairs(ui.THEME_ORDER) do
            if (imgui.Selectable(('%s##pt_panel_theme_%s'):fmt(ui.THEMES[name].label, name), ui.theme_name == name)) then
                set_theme(name);
            end
        end
        imgui.EndCombo();
    end
end

local FONT_LABELS = { normal = 'Normal', outline = 'Outlined', game = 'Game' };

-- Only the game window themes change their text, so the row is only there for them.
local function font_row(width)
    if (not ui.framed) then
        return;
    end
    local indent       = settings_label('Font');
    local button_width = (width - indent - (#ui.FONTS - 1) * 8) / #ui.FONTS;
    for index, name in ipairs(ui.FONTS) do
        if (index > 1) then
            imgui.SameLine();
        end
        if (toggle_button(('%s##pt_panel_font_%s'):fmt(FONT_LABELS[name], name), ctx.settings.font == name, button_width)) then
            set_font(name);
        end
    end
end

local function draw_settings(width, tab)
    if (not pt.show_settings) then
        return;
    end

    imgui.Spacing();
    ui.text(COLOR.muted, 'SETTINGS');
    settings_row('Scale', 'scale', 0.5, 3.0, '%.2f', 0.05, width, false);
    settings_row('Opacity', 'alpha', 0.3, 1.0, '%.2f', 0.01, width, true);
    theme_row(width);
    font_row(width);

    local button_width = (width - 16) / 3;
    if (toggle_button('Lock##pt_panel_lock', ctx.settings.locked, button_width)) then
        ctx.settings.locked = not ctx.settings.locked;
        settings.save();
    end
    imgui.SameLine();
    if (toggle_button('Reset Position##pt_panel_pos', false, button_width)) then
        pt.reset_position = true;
    end
    imgui.SameLine();
    if (toggle_button('Reset Session##pt_panel_session', false, button_width)) then
        tab.reset_session();
    end
    if (toggle_button('Switch tab when I fish, dig or gather##pt_panel_auto', ctx.settings.auto_switch, width)) then
        ctx.settings.auto_switch = not ctx.settings.auto_switch;
        settings.save();
    end
    if (toggle_button('Compact Mode##pt_panel_compact', ctx.settings.compact, width)) then
        toggle_compact();
    end
    imgui.Separator();
end

local function draw_context_menu(tab)
    if (not imgui.BeginPopupContextWindow()) then
        return;
    end
    local reset_label = ('Reset %s Session'):fmt(tab.label);
    local width       = ui.menu_width({ 'Lock Window', 'Switch Tab Automatically', 'Compact Mode', reset_label, 'Reset Position', 'Hide' });

    if (ui.menu_item('Lock Window', ctx.settings.locked, width)) then
        ctx.settings.locked = not ctx.settings.locked;
        settings.save();
    end
    if (ui.menu_item('Switch Tab Automatically', ctx.settings.auto_switch, width)) then
        ctx.settings.auto_switch = not ctx.settings.auto_switch;
        settings.save();
    end
    if (ui.menu_item('Compact Mode', ctx.settings.compact, width)) then
        toggle_compact();
    end
    if (imgui.BeginMenu('Theme')) then
        local names = {};
        for index, name in ipairs(ui.THEME_ORDER) do
            names[index] = ui.THEMES[name].label;
        end
        local names_width = ui.menu_width(names);
        for _, name in ipairs(ui.THEME_ORDER) do
            if (ui.menu_item(ui.THEMES[name].label, ctx.settings.theme == name, names_width)) then
                set_theme(name);
            end
        end
        imgui.EndMenu();
    end
    if (ui.menu_item(reset_label, nil, width)) then
        tab.reset_session();
    end
    if (ui.menu_item('Reset Position', nil, width)) then
        pt.reset_position = true;
    end
    if (ui.menu_item('Hide', nil, width)) then
        ctx.settings.visible = false;
        settings.save();
    end
    imgui.Separator();
    menu_slider('Scale', 'scale', 0.5, 3.0, '%.2f', 0.05, false);
    menu_slider('Opacity', 'alpha', 0.3, 1.0, '%.2f', 0.01, true);
    imgui.EndPopup();
end

local function remember_position()
    local x, y = ui.vec2(imgui.GetWindowPos());
    if (not x or not y) then
        return;
    end
    x = math.floor(x);
    y = math.floor(y);
    if (x == ctx.settings.x and y == ctx.settings.y) then
        return;
    end
    ctx.settings.x = x;
    ctx.settings.y = y;
    if (os.clock() - pt.last_pos_save > 1.0) then
        pt.last_pos_save = os.clock();
        settings.save();
    end
end

-- Every tab gets the same width, so the window doesn't jump when you switch.
local function window_width(scale)
    local width = ui.BASE_WIDTH * scale;
    for _, tab in ipairs(TABS) do
        width = math.max(width, tab.fit_width(width, scale));
    end
    -- Room for each row of tab buttons. This runs before the scaled font is pushed, so the labels
    -- are scaled here.
    for _, row in ipairs(TAB_ROWS) do
        local needed = (#row - 1) * 8;
        for _, tab in ipairs(row) do
            needed = needed + text_width(tab.label) * scale + 16;
        end
        width = math.max(width, needed);
    end
    return width;
end

local function draw_compact(width, scale, tab, font, font_size)
    local count, limit = tab.progress();
    ui.text(COLOR.muted, tab.label);
    local top = imgui.GetCursorPosY();
    local drop, height = ui.big_number((limit and count >= limit) and COLOR.success or COLOR.text, tostring(count), font, font_size);
    imgui.SetCursorPosY(top + drop);
    ui.text(COLOR.muted, limit and ('/ %d'):fmt(limit) or 'finds');
    imgui.SameLine(0, 12 * scale);
    imgui.SetCursorPosY(top + (height - imgui.GetFrameHeight()) / 2);
    draw_cog(scale);
    draw_settings(width, tab);
end

local function render_main(scale, width)
    local tab = active_tab();
    if (not ctx.settings.visible or not tab.ready()) then
        return;
    end

    if (pt.place_window) then
        imgui.SetNextWindowPos({ ctx.settings.x, ctx.settings.y }, ImGuiCond_Always);
        pt.place_window = false;
    end

    local flags = ui.window_flags(ctx.settings.locked);
    if (ctx.settings.compact or ui.framed) then
        flags = bit.bor(flags, ImGuiWindowFlags_NoTitleBar);
    end

    local is_open = T{ true };
    if (imgui.Begin('PhoenixTracker##phoenixtracker', is_open, flags)) then
        ui.window_begun();
        local font      = imgui.GetFont();
        local font_size = imgui.GetFontSize() * scale;
        imgui.PushFont(font, font_size);
        if (ctx.settings.compact) then
            ui.decorate(scale);
            draw_compact(width, scale, tab, font, font_size);
        else
            ui.decorate(scale, 'PhoenixTracker');
            draw_header(width, scale, tab);
            draw_settings(width, tab);
            draw_tabs(width, scale);
            tab.draw(width, scale, font, font_size);
        end
        draw_context_menu(tab);
        remember_position();
        imgui.PopFont();
    end
    ui.window_ended();
    imgui.End();

    if (not is_open[1]) then
        ctx.settings.visible = false;
        settings.save();
    end
end

-- Applied before the windows are drawn, so remember_position doesn't save the old spot back.
local function reset_positions()
    ctx.settings.x = default_settings.x;
    ctx.settings.y = default_settings.y;
    for _, tab in ipairs(TABS) do
        tab.reset_positions();
    end
    pt.place_window   = true;
    pt.reset_position = false;
    settings.save();
end

local function render()
    if (pt.reset_position) then
        reset_positions();
    end

    local scale = ctx.settings.scale;
    ui.begin_frame(scale, ctx.settings.font);
    local width = window_width(scale);

    local color_count, var_count = ui.push_theme(ctx.settings.alpha);
    render_main(scale, width);
    -- A popup keeps the standard width. It doesn't need the room the main window makes for its rows
    -- of buttons.
    for _, tab in ipairs(TABS) do
        tab.render_popups(scale, ui.BASE_WIDTH * scale);
    end
    imgui.PopStyleVar(var_count);
    imgui.PopStyleColor(color_count);
end

-----------------------------------
-- Commands
-----------------------------------
-- Activity commands go straight to their tab; /ptrack works on whichever tab is open.
-- Plain tables, not T{}: looking up "last" in a T{} returns the table.last function, so chat
-- starting with "last" would be mistaken for a command, and "/ptrack sort" for a tab.
local COMMANDS = {
    ['/pfish']     = fishing,
    ['/pdig']      = digging,
    ['/pharvest']  = harvesting,
    ['/plog']      = logging,
    ['/pmine']     = mining,
    ['/pexcavate'] = excavation,
};
local TAB_WORDS = {
    fish = fishing, fishing = fishing, dig = digging, digging = digging,
    harvest = harvesting, harvesting = harvesting, mine = mining, mining = mining,
    log = logging, logging = logging,
    excavate = excavation, excavation = excavation,
};

local THEME_LIST = table.concat(ui.THEME_ORDER, ' | ');
local FONT_LIST  = table.concat(ui.FONTS, ' | ');

local function print_help(prefix, tab)
    ui.say(('%s - show or hide the window'):fmt(prefix));
    if (prefix == '/ptrack') then
        ui.say('/ptrack fish | dig | harvest | log | mine | excavate - open that tab');
    end
    ui.say(('%s scale <0.5-3> - window size'):fmt(prefix));
    ui.say(('%s auto - switch tabs automatically when you fish, dig or gather, on or off'):fmt(prefix));
    ui.say(('%s compact - show only today\'s count, on or off'):fmt(prefix));
    ui.say(('%s theme <%s> - change the window\'s look'):fmt(prefix, THEME_LIST));
    ui.say(('%s font <%s> - text in the game window themes: normal, outlined, or the game\'s own font at scale 1'):fmt(prefix, FONT_LIST));
    tab.help(prefix);
end

ashita.events.register('command', 'phoenixtracker_command', function (e)
    local args = e.command:args();
    if (#args == 0) then
        return;
    end
    local command = args[1]:lower();
    if (command ~= '/ptrack' and command ~= '/phoenixtracker' and not COMMANDS[command]) then
        return;
    end
    e.blocked = true;

    local prefix = command == '/phoenixtracker' and '/ptrack' or command;
    local tab    = COMMANDS[command] or active_tab();
    local sub    = (args[2] or ''):lower();

    if (sub == '') then
        -- Activity commands open their own tab, or hide the window if it's already showing it.
        if (COMMANDS[command] and (not ctx.settings.visible or ctx.settings.tab ~= tab.key)) then
            ctx.settings.visible = true;
            select_tab(tab);
        else
            ctx.settings.visible = not ctx.settings.visible;
        end
        settings.save();
    elseif (TAB_WORDS[sub]) then
        ctx.settings.visible = true;
        select_tab(TAB_WORDS[sub]);
        settings.save();
    elseif (sub == 'show' or sub == 'hide') then
        ctx.settings.visible = sub == 'show';
        if (sub == 'show' and COMMANDS[command]) then
            select_tab(tab);
        end
        settings.save();
    elseif (sub == 'scale') then
        local scale = tonumber(args[3]);
        -- tonumber accepts "nan", which no clamp can bring back into range.
        if (not scale or scale ~= scale) then
            ui.say(('Usage: %s scale <0.5-3>'):fmt(prefix));
            return;
        end
        ctx.settings.scale = math.min(3.0, math.max(0.5, scale));
        settings.save();
    elseif (sub == 'font') then
        local font = (args[3] or ''):lower();
        if (not is_font(font)) then
            ui.say(('Usage: %s font <%s>'):fmt(prefix, FONT_LIST));
            return;
        end
        set_font(font);
        ui.say(('Font set to %s.%s'):fmt(font, ui.framed and '' or ' It shows in the game window themes, like Classic.'));
    elseif (sub == 'auto') then
        ctx.settings.auto_switch = not ctx.settings.auto_switch;
        settings.save();
        ui.say(ctx.settings.auto_switch and 'Tabs switch when you fish, dig or gather.' or 'Tabs only switch when you pick one.');
    elseif (sub == 'compact') then
        toggle_compact();
        ui.say(ctx.settings.compact and 'Compact Mode on: only today\'s count is shown.' or 'Compact Mode off.');
    elseif (sub == 'theme') then
        local name = (args[3] or ''):lower();
        if (not ui.THEMES[name]) then
            ui.say(('Usage: %s theme <%s>'):fmt(prefix, THEME_LIST));
            return;
        end
        set_theme(name);
        ui.say(('%s theme.'):fmt(ui.THEMES[name].label));
    elseif (not tab.command(sub, args, prefix)) then
        print_help(prefix, tab);
    end
end);

-----------------------------------
-- Events
-----------------------------------
ashita.events.register('packet_in', 'phoenixtracker_packet_in', function (e)
    for _, tab in ipairs(TABS) do
        tab.packet_in(e);
    end
end);

ashita.events.register('d3d_present', 'phoenixtracker_present', function ()
    for _, tab in ipairs(TABS) do
        tab.present();
    end
    render();
end);

ashita.events.register('unload', 'phoenixtracker_unload', function ()
    for _, tab in ipairs(TABS) do
        tab.unload();
    end
end);

settings.register('settings', 'phoenixtracker_settings_update', function (s)
    if (s) then
        ctx.settings = s;
    end
    ctx.settings.theme = ui.use(ctx.settings.theme);
    migrate_settings();
    settings.save();
    pt.place_window = true;
    for _, tab in ipairs(TABS) do
        tab.reload();
    end
end);
