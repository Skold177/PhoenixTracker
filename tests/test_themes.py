"""Themes: picking one and what each fills ui.COLOR with."""

import unittest

from support import Harness


def hex_color(text):
    return [int(text[i:i + 2], 16) / 255 for i in (0, 2, 4)]


class ThemeTests(unittest.TestCase):
    def setUp(self):
        self.h = Harness()
        self.h.start_main()
        self.ui = self.h.load('ui')

    def command(self, text):
        return self.h.dispatch('command', command=text, blocked=False)

    def render(self):
        self.h.dispatch('d3d_present')

    def color(self, name):
        value = self.ui.COLOR[name]
        return [value[1], value[2], value[3]]

    def assertColor(self, name, expected):
        for got, want in zip(self.color(name), expected):
            self.assertAlmostEqual(got, want, places=4)

    def test_phoenix_is_the_starting_theme_with_the_original_palette(self):
        self.render()
        self.assertEqual(self.h.settings.theme, 'phoenix')
        self.assertColor('abyss', hex_color('180e0e'))
        self.assertColor('royal', hex_color('c55151'))
        self.assertColor('peach', hex_color('d2abab'))

    def test_a_theme_refills_the_same_colour_table_the_tabs_hold(self):
        held = self.ui.COLOR
        self.command('/ptrack theme neutral')
        self.render()
        self.assertTrue(self.h.lua.eval('rawequal')(self.ui.COLOR, held))
        self.assertColor('royal', hex_color('3f6fb8'))
        self.command('/ptrack theme phoenix')
        self.render()
        self.assertColor('royal', hex_color('c55151'))

    def test_neutral_has_no_red_buttons_on_a_red_background(self):
        self.command('/ptrack theme neutral')
        for name in ('abyss', 'royal'):
            r, g, b = self.color(name)
            self.assertLessEqual(r, max(g, b) + 0.02, f'{name} is red')

    def test_theme_names_ignore_case(self):
        self.command('/ptrack theme NEUTRAL')
        self.assertEqual(self.h.settings.theme, 'neutral')
        self.command('/pdig theme Classic')
        self.assertEqual(self.h.settings.theme, 'classic')

    def test_every_tab_draws_under_every_theme(self):
        # The test client has no game files, so the game window themes draw their plain background.
        for theme in self.ui.THEME_ORDER.values():
            self.command('/ptrack theme ' + theme)
            for font in self.ui.FONTS.values():
                self.command('/ptrack font ' + font)
                for tab in ('fish', 'dig', 'harvest', 'log', 'mine', 'excavate'):
                    with self.subTest(theme=theme, font=font, tab=tab):
                        self.h.settings.tab = tab
                        self.render()

    def drawn(self):
        return list(self.h.lua.globals().drawn_text.values())

    def test_outlined_font_still_draws_text_outside_plain_ascii_the_normal_way(self):
        ui = self.h.load('ui')
        self.command('/ptrack theme classic')
        self.command('/ptrack font outline')
        self.render()
        self.h.lua.execute('drawn_text = {}')
        ui.text(ui.COLOR.text, 'Nameの')
        ui.text(ui.COLOR.text, 'Plain')
        self.assertNotIn('Nameの', self.drawn())
        self.assertIn('Nameの', self.h.text)
        self.assertEqual(self.drawn().count('Plain'), 10)


if __name__ == '__main__':
    unittest.main()
