import unittest

from support import Harness, packet


class TrackerIntegrationTests(unittest.TestCase):
    def setUp(self):
        self.h = Harness()
        self.h.start_main()

    def command(self, text):
        return self.h.dispatch('command', command=text, blocked=False)

    def test_activity_aliases_open_and_toggle_their_own_tabs(self):
        for prefix, key in (('/pfish', 'fish'), ('/pdig', 'dig'),
                            ('/pharvest', 'harvest'), ('/plog', 'log'), ('/pmine', 'mine'),
                            ('/pexcavate', 'excavate')):
            with self.subTest(prefix=prefix):
                self.h.settings.visible = False
                self.assertTrue(self.command(prefix).blocked)
                self.assertTrue(self.h.settings.visible)
                self.assertEqual(self.h.settings.tab, key)
                self.command(prefix)
                self.assertFalse(self.h.settings.visible)
                self.h.settings.tab = 'different'
                self.command(prefix + ' show')
                self.assertTrue(self.h.settings.visible)
                self.assertEqual(self.h.settings.tab, key)

    def test_tracker_accepts_short_and_full_activity_names(self):
        for word, key in (('fish', 'fish'), ('fishing', 'fish'), ('dig', 'dig'),
                          ('digging', 'dig'), ('harvest', 'harvest'),
                          ('harvesting', 'harvest'), ('log', 'log'), ('logging', 'log'), ('mine', 'mine'),
                          ('mining', 'mine'), ('excavate', 'excavate'),
                          ('excavation', 'excavate')):
            self.command('/ptrack ' + word)
            self.assertEqual(self.h.settings.tab, key)
        self.assertFalse(self.command('/unrelated mine').blocked)

    def test_subcommand_named_like_a_table_method_is_not_mistaken_for_a_tab(self):
        # Ashita's T{} tables answer to every table method name; the stub's answers to concat.
        self.command('/ptrack concat')
        self.assertEqual(self.h.settings.tab, 'fish')
        self.assertIn('/ptrack - show or hide the window', self.h.messages)

    def test_chat_starting_with_a_table_method_name_is_left_alone(self):
        # Plain chat reaches the command event too, and the stub's T{} answers to concat.
        for text in ('concat', 'concat the party'):
            with self.subTest(text=text):
                self.assertFalse(self.command(text).blocked)
        self.assertEqual(self.h.messages, [])

    def test_scale_rejects_a_value_that_is_not_a_number(self):
        self.command('/ptrack scale nan')
        self.assertEqual(self.h.settings.scale, 1.0)
        self.assertIn('Usage: /ptrack scale <0.5-3>', self.h.messages)

    def test_logging_out_and_in_as_another_character_keeps_their_counts_apart(self):
        self.h.state.zone = 62
        npc, event = next(iter(self.h.load('helmdata').types[4].zones[62].npcs.items()))

        def swing(sequence):
            self.h.dispatch('packet_in', id=0x034, data=packet(64, u32={4: npc}, u16={2: sequence, 0x2A: 62, 0x2C: event}))

        swing(1)
        # Ashita's settings library reports the logout, then the next character's login.
        current = dict(self.h.settings.items())
        self.h.settings_update(current, name='', server_id=0)
        self.h.dispatch('d3d_present')
        self.h.settings_update(current, name='Second', server_id=67890)
        swing(2)
        swing(3)
        saved = self.h.data['helm_daily.lua']
        self.assertEqual((saved['Tester'][4].attempts, saved['Second'][4].attempts), (1, 2))

    def test_all_tabs_render_and_gathering_buttons_fit_both_small_and_large_scales(self):
        for scale in (0.5, 1, 3):
            self.h.settings.scale = scale
            for key in ('fish', 'dig', 'harvest', 'log', 'mine', 'excavate'):
                self.h.settings.tab = key
                self.h.buttons.clear()
                self.h.dispatch('d3d_present')
                buttons = [(label.split('##')[0], width) for label, width in self.h.buttons
                           if '##pt_tab_' in label]
                self.assertEqual([label for label, _ in buttons],
                                 ['Fishing', 'Digging', 'Harvesting', 'Logging', 'Mining', 'Excavation'])
                for label, width in buttons:
                    self.assertGreaterEqual(width, len(label) * 7 * scale + 16)
                # Both rows fill the same width, whatever each button needs for its own label.
                self.assertAlmostEqual(sum(width for _, width in buttons[:2]) + 8,
                                       sum(width for _, width in buttons[2:]) + 24)

    def test_window_and_hook_popup_follow_the_scale(self):
        self.h.lua.execute("""
            local fishing = require('fishing')
            local real = fishing.render_popups
            fishing.render_popups = function(scale, width) popup_width = width; return real(scale, width) end
        """)
        content = {}
        for scale in (0.5, 1):
            self.h.settings.scale = scale
            self.h.settings.tab = 'fish'
            self.h.buttons.clear()
            self.h.dispatch('d3d_present')
            tabs = [width for label, width in self.h.buttons if '##pt_tab_' in label]
            content[scale] = tabs[0] + tabs[1] + 8
            # The popup keeps the standard width, however wide the main window's button rows make it.
            self.assertEqual(self.h.lua.globals().popup_width, 360 * scale)
        # Labels drawn at half size need about half the room, not their full-size width.
        self.assertEqual(content[1], 360)
        self.assertLess(content[0.5], 0.65 * content[1])

    def test_valid_gathering_events_auto_switch_only_to_the_matching_activity(self):
        data = self.h.load('helmdata')
        for type_id, zid, key in ((1, 115, 'harvest'), (2, 173, 'excavate'), (3, 123, 'log'), (4, 62, 'mine')):
            self.h.state.zone = zid
            npc, event = next(iter(data.types[type_id].zones[zid].npcs.items()))
            body = packet(64, u32={4: npc}, u16={0x2A: zid, 0x2C: event})
            self.h.settings.tab = 'fish'
            self.h.dispatch('packet_in', id=0x034, data=body)
            self.assertEqual(self.h.settings.tab, key)
            self.h.settings.auto_switch = False
            self.h.settings.tab = 'dig'
            self.h.dispatch('packet_in', id=0x034, data=body)
            self.assertEqual(self.h.settings.tab, 'dig')
            self.h.settings.auto_switch = True
            unrelated = packet(64, u32={4: npc + 500}, u16={0x2A: zid, 0x2C: event})
            self.h.dispatch('packet_in', id=0x034, data=unrelated)
            self.assertEqual(self.h.settings.tab, 'dig')

    def test_compact_mode_shows_only_the_tab_todays_count_its_limit_and_the_cog(self):
        self.command('/ptrack compact')
        self.assertTrue(self.h.settings.compact)
        for key, expected in (('fish', ['Fishing', '0', '/ 200']), ('dig', ['Digging', '0', '/ 100']),
                              ('mine', ['Mining', '0', 'finds'])):
            with self.subTest(tab=key):
                self.h.settings.tab = key
                self.h.text.clear()
                self.h.buttons.clear()
                self.h.dispatch('d3d_present')
                self.assertEqual(self.h.text, expected)
                self.assertEqual([label for label, _ in self.h.buttons], ['##pt_settings'])
        self.command('/ptrack compact')
        self.assertFalse(self.h.settings.compact)

    def test_classic_theme_draws_without_the_game_texture_and_ignores_unknown_names(self):
        ui = self.h.ui
        phoenix_abyss = list(ui.COLOR.abyss.values())
        self.command('/ptrack theme classic')
        self.assertEqual(self.h.settings.theme, 'classic')
        self.assertNotEqual(list(ui.COLOR.abyss.values()), phoenix_abyss)
        for compact in (False, True):
            self.h.settings.compact = compact
            self.h.dispatch('d3d_present')
        warnings = [m for m in self.h.messages if m.startswith('Theme art:')]
        self.assertEqual(warnings, ['Theme art: could not open ROM/0/19.DAT, using a plain background.'])
        for word in ('sort', 'concat', ''):
            with self.subTest(word=word):
                self.command('/ptrack theme ' + word)
                self.assertEqual(self.h.settings.theme, 'classic')
        self.assertIn('Usage: /ptrack theme <phoenix | neutral | classic | lines | silver | violet | stone | gray | parchment | teal>', self.h.messages)
        self.command('/ptrack theme phoenix')
        self.assertEqual(list(ui.COLOR.abyss.values()), phoenix_abyss)

    def test_every_theme_sets_every_colour_and_draws_both_window_sizes(self):
        ui = self.h.ui
        names = list(ui.THEME_ORDER.values())
        self.assertEqual(sorted(names), sorted(ui.THEMES.keys()))
        keys = set(ui.THEMES.phoenix.colors.keys())
        for name in names:
            with self.subTest(theme=name):
                self.assertEqual(set(ui.THEMES[name].colors.keys()), keys)
                self.command('/ptrack theme ' + name)
                self.assertEqual(self.h.settings.theme, name)
                self.assertEqual(ui.framed, name not in ('phoenix', 'neutral'))
                for compact in (False, True):
                    self.h.settings.compact = compact
                    self.h.dispatch('d3d_present')
        # Each game style looks for its own file once, however many frames are drawn.
        files = [m.split('ROM/0/')[1].split('.')[0] for m in self.h.messages if m.startswith('Theme art:')]
        self.assertEqual(files, ['19', '14', '15', '16', '17', '18', '20', '21'])

    def test_settings_panel_dropdown_changes_the_theme(self):
        self.h.lua.execute("""
            local imgui = require('imgui')
            local real = imgui.Button
            imgui.Button = function(label, size) return real(label, size) or label == state.click end
        """)
        self.h.state.click = '##pt_settings'
        self.h.dispatch('d3d_present')
        self.h.state.click = 'Teal##pt_panel_theme_teal'
        self.h.dispatch('d3d_present')
        self.assertEqual(self.h.settings.theme, 'teal')
        self.h.state.click = None
        self.h.combo_items.clear()
        self.h.dispatch('d3d_present')
        self.assertEqual([label.split('##')[0] for label, _ in self.h.combo_items],
                         ['Phoenix', 'Neutral', 'Classic', 'Lines', 'Silver', 'Violet', 'Stone', 'Gray', 'Parchment', 'Teal'])
        self.assertEqual([label.split('##')[0] for label, on in self.h.combo_items if on], ['Teal'])

    def test_game_window_frames_never_clip_past_the_screen_edge(self):
        for theme in ('classic', 'lines'):
            self.check_frame_clips(theme)

    def check_frame_clips(self, theme):
        self.command('/ptrack theme ' + theme)
        self.h.lua.execute("""
            local imgui = require('imgui')
            clips = {}
            local list = setmetatable({ PushClipRect = function(_, a, b, intersect)
                if not intersect then clips[#clips + 1] = { a[1], a[2], b[1], b[2] } end
            end }, { __index = function() return function() end end })
            imgui.GetWindowDrawList = function() return list end
            imgui.GetWindowPos = function() return window_x, window_y end
        """)
        lua = self.h.lua.globals()
        for x, y, visible in ((0, 0, True), (1700, 900, True), (-200, -50, True), (1900, 1070, True),
                              (3000, 3000, False)):
            with self.subTest(theme=theme, x=x, y=y):
                lua.window_x, lua.window_y = x, y
                lua.clips = self.h.lua.table()
                self.h.dispatch('d3d_present')
                clips = [list(clip.values()) for clip in lua.clips.values()]
                self.assertEqual(bool(clips), visible)
                for left, top, right, bottom in clips:
                    self.assertTrue(0 <= left < right <= 1920 and 0 <= top < bottom <= 1080, (left, top, right, bottom))

    def test_mining_commands_work_while_another_tab_is_selected(self):
        self.h.state.zone = 62
        self.command('/pmine fatigue 4')
        self.assertEqual(self.h.settings.tab, 'fish')
        self.assertIn('Rare find count set to 4.', self.h.messages)
        self.command('/ptrack mining')
        self.h.text.clear()
        self.h.dispatch('d3d_present')
        self.assertIn('4 / 5', self.h.text)
        self.command('/pmine reset')
        self.h.text.clear()
        self.h.dispatch('d3d_present')
        self.assertIn('4 / 5', self.h.text)


if __name__ == '__main__':
    unittest.main()
