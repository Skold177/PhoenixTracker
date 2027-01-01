"""The game's own font: reading letter widths from the font sheet, and when it's used."""

import unittest

from support import Harness

SHEET_WIDTH = 1024
ROWS = 32          # the two rows of 16 x 16 cells that hold the plain ASCII letters


def dxt3_sheet(pixels):
    """DXT3 blocks for a 1024 x 32 sheet with the given (x, y) pixels opaque."""
    blocks_wide = SHEET_WIDTH // 4
    data = bytearray(blocks_wide * (ROWS // 4) * 16)
    for x, y in pixels:
        block = (y // 4) * blocks_wide + (x // 4)
        pixel = (y % 4) * 4 + (x % 4)
        index = block * 16 + pixel // 2
        data[index] |= 0x0F if pixel % 2 == 0 else 0xF0
    return bytes(data)


def cell_origin(char):
    index = ord(char) - 0x20
    return (index % 64) * 16, (index // 64) * 16


class GlyphWidthTests(unittest.TestCase):
    def setUp(self):
        self.h = Harness()
        self.gamefont = self.h.load('gamefont')

    def texture(self, pixels, fourcc='DXT3'):
        return self.h.table({'width': SHEET_WIDTH, 'height': ROWS, 'format': fourcc,
                             'blocks': dxt3_sheet(pixels)})

    def test_each_letter_is_as_wide_as_its_drawn_columns(self):
        ax, ay = cell_origin('A')
        ix, iy = cell_origin('i')
        pixels = [(ax + x, ay + y) for x in range(3, 10) for y in range(2, 13)]
        pixels += [(ix + 5, iy + 4), (ix + 6, iy + 9)]
        widths = self.gamefont.glyph_widths(self.texture(pixels))
        self.assertEqual((widths[ord('A')]['left'], widths[ord('A')]['width']), (3, 7))
        self.assertEqual((widths[ord('i')]['left'], widths[ord('i')]['width']), (5, 2))

    def test_letters_with_nothing_drawn_are_left_out(self):
        widths = self.gamefont.glyph_widths(self.texture([]))
        self.assertIsNone(widths[ord('B')])
        self.assertIsNone(widths[ord(' ')])

    def test_only_dxt3_sheets_are_read(self):
        self.assertIsNone(self.gamefont.glyph_widths(self.texture([], fourcc='DXT1')))


class DoubleAlphaTests(unittest.TestCase):
    def test_alpha_doubles_up_to_opaque_and_colour_is_untouched(self):
        h = Harness()
        gamefont = h.load('gamefont')
        alpha = bytes([0x00, 0x21, 0x84, 0xFF, 0x77, 0x08, 0x80, 0x10])
        colour = bytes(range(8))
        doubled = gamefont.double_alpha(h.table({'width': 4, 'height': 4, 'format': 'DXT3',
                                                'blocks': alpha + colour}))
        as_bytes = h.lua.eval('function(t) return { t.blocks:byte(1, -1) } end')
        self.assertEqual(bytes(as_bytes(doubled).values()),
                         bytes([0x00, 0x42, 0xF8, 0xFF, 0xEE, 0x0F, 0xF0, 0x20]) + colour)
        self.assertIsNone(gamefont.double_alpha(h.table({'format': 'DXT1', 'blocks': b''})))

    def test_black_specks_in_a_drawn_outline_take_the_outline_grey(self):
        h = Harness()
        gamefont = h.load('gamefont')
        grey, black = 0x2800, 0x0000                 # red 41ish and 0, as the digit outlines are
        # Pixel 0 drawn and black (index 1), pixel 1 drawn and grey (index 0), pixel 2 see-through
        # and black, the rest see-through grey.
        alpha = bytes([0xFF, 0x00]) + bytes(6)
        colour = grey.to_bytes(2, 'little') + black.to_bytes(2, 'little') + bytes([0b00000001, 0b00000000, 0, 0])
        block = alpha + colour
        evened = gamefont.even_outline(h.table({'width': 4, 'height': 4, 'format': 'DXT3', 'blocks': block}))
        as_bytes = h.lua.eval('function(t) return { t.blocks:byte(1, -1) } end')
        out = bytes(as_bytes(evened).values())
        self.assertEqual(out[:12], block[:12])
        self.assertEqual(out[12] & 0b11, 0)          # the drawn black pixel now uses the grey
        self.assertEqual(out[12] & 0b110000, 0)      # the see-through one was left alone
        self.assertIsNone(gamefont.even_outline(h.table({'format': 'DXT1', 'blocks': b''})))

    def test_each_digit_box_is_inside_the_sheet_and_in_order(self):
        digits = Harness().load('gamefont').DIGITS
        boxes = [tuple(digits[str(d)].values()) for d in range(10)]
        for left, right in boxes:
            self.assertTrue(0 <= left < right <= 256)
        self.assertEqual(boxes, sorted(boxes))


# A stand-in for the game font: every letter five pixels wide.
FAKE_FONT = r'''
local glyphs = {}
fake_numbers = nil
for code = 0x21, 0x7E do glyphs[code] = { left = 0, width = 5 } end
require('gamefont').get = function()
    return { id = 77, width = 1024, height = 2048, glyphs = glyphs, numbers = fake_numbers }
end
'''


class GameFontTests(unittest.TestCase):
    def setUp(self):
        self.h = Harness()
        self.h.lua.execute(FAKE_FONT)
        self.h.start_main()
        self.ui = self.h.load('ui')
        self.command('/ptrack font game')

    def command(self, text):
        self.h.dispatch('command', command=text, blocked=False)

    def render(self):
        self.h.lua.execute('drawn_images = {}; drawn_text = {}')
        self.h.dispatch('d3d_present')

    def images(self):
        return len(list(self.h.lua.globals().drawn_images.values()))

    def test_a_game_theme_at_scale_one_measures_and_draws_in_the_game_font(self):
        self.command('/ptrack theme classic')
        self.render()
        # Five pixels a letter, one between letters, four for a space, nothing after the last letter.
        self.assertEqual(self.ui.text_width('AB'), 11)
        self.assertEqual(self.ui.text_width('A B'), 15)
        self.assertGreater(self.images(), 0)

    def test_the_game_font_is_only_used_at_scale_one(self):
        self.command('/ptrack theme classic')
        self.h.settings.scale = 1.5
        self.render()
        self.assertEqual(self.images(), 0)
        self.assertNotEqual(self.ui.text_width('AB'), 11)

    def test_other_themes_never_use_it(self):
        for theme in ('phoenix', 'neutral'):
            with self.subTest(theme=theme):
                self.command('/ptrack theme ' + theme)
                self.render()
                self.assertEqual(self.images(), 0)

    def test_every_game_window_theme_uses_it(self):
        for theme in ('classic', 'lines', 'silver', 'violet', 'stone', 'gray', 'parchment', 'teal'):
            with self.subTest(theme=theme):
                self.command('/ptrack theme ' + theme)
                self.render()
                self.assertGreater(self.images(), 0)

    def test_font_choices_switch_how_text_is_drawn(self):
        self.command('/ptrack theme classic')
        for font, outlined in (('outline', True), ('normal', False)):
            with self.subTest(font=font):
                self.command('/ptrack font ' + font)
                self.assertEqual(self.h.settings.font, font)
                self.render()
                self.assertEqual(self.images(), 0)
                drawn = list(self.h.lua.globals().drawn_text.values())
                # Outlined text is drawn ten times: eight outline copies and two for the stroke.
                self.assertEqual(drawn.count('DAILY CATCHES'), 10 if outlined else 0)

    def test_each_letter_is_drawn_with_a_ring_then_its_fill(self):
        self.command('/ptrack theme classic')
        self.render()
        self.h.lua.execute('drawn_images = {}')
        self.ui.text(self.ui.COLOR.text, 'AB')
        # Eight ring copies and one fill for each of the two letters.
        self.assertEqual(self.images(), 18)

    def test_dark_text_on_a_bright_banner_gets_no_ring(self):
        self.command('/ptrack theme classic')
        self.render()
        self.h.lua.execute('drawn_images = {}')
        self.ui.text(self.h.lua.table(0.1, 0.1, 0.1, 1), 'AB')
        self.assertEqual(self.images(), 2)

    def use_numbers(self):
        self.h.lua.execute("fake_numbers = { id = 88, width = 256, height = 256, top = 131, bottom = 154, "
                           "digits = require('gamefont').DIGITS }")

    def big(self, text):
        self.h.lua.execute('drawn_images = {}; drawn_text = {}')
        drop, _ = self.ui.big_number(self.ui.COLOR.text, text, self.h.lua.eval('{}'), 16)
        return drop, [i for i in self.h.lua.globals().drawn_images.values()]

    def test_the_daily_count_uses_the_game_digits_when_they_loaded(self):
        self.use_numbers()
        self.command('/ptrack theme classic')
        self.render()
        drop, images = self.big('163')
        self.assertEqual(images, [88, 88, 88])
        self.assertGreater(drop, 0)

    def test_the_count_falls_back_to_the_normal_font(self):
        self.command('/ptrack theme classic')
        self.render()
        for text, numbers in (('163', False), ('1,234', True)):
            with self.subTest(text=text, numbers=numbers):
                if numbers:
                    self.use_numbers()
                    self.render()
                _, images = self.big(text)
                self.assertNotIn(88, images)

    def test_table_headers_menus_and_sliders_use_the_game_font_under_classic(self):
        self.command('/ptrack theme classic')
        self.render()
        self.h.lua.execute("""
            local imgui = require('imgui')
            local names = { [0] = 'Item', 'Qty' }
            imgui.TableGetColumnCount = function() return 2 end
            imgui.TableGetColumnName = function(i) return names[i] end
            imgui.TableSetColumnIndex = function() return true end
            imgui_calls = {}
            imgui.TableHeadersRow = function() imgui_calls[#imgui_calls + 1] = 'TableHeadersRow' end
            imgui.MenuItem = function() imgui_calls[#imgui_calls + 1] = 'MenuItem' end
            imgui.SliderFloat = function(_, _, _, _, format) imgui_calls[#imgui_calls + 1] = 'Slider ' .. format end
            drawn_images = {}
        """)
        self.ui.table_headers()
        self.ui.menu_item('Hide', None, 120)
        self.ui.slider('##s', self.h.lua.table(1.0), 0.5, 3.0, '%.2f', 0)
        calls = list(self.h.lua.globals().imgui_calls.values())
        self.assertNotIn('TableHeadersRow', calls)
        self.assertNotIn('MenuItem', calls)
        self.assertIn('Slider ', calls)                 # ImGui draws no value of its own
        self.assertGreater(self.images(), 0)

    def test_another_addon_leaving_imgui_at_another_size_does_not_switch_fonts(self):
        # Between windows ImGui can be left at another addon's size (one did when targeting). Inside
        # our own window it's back to the window's size, so the game font must stay on.
        self.command('/ptrack theme classic')
        self.h.lua.execute("""
            local imgui = require('imgui')
            local size = 21
            begun = {}
            imgui.GetFontSize = function() return size end
            imgui.PushFont = function() end
            imgui.PopFont = function() end
            imgui.Begin = function(name) begun[#begun + 1] = name; size = 16; return true end
            imgui.End = function() size = 21 end
        """)
        self.render()
        self.assertGreater(self.images(), 0)
        self.assertEqual(self.ui.text_width('AB'), 11)

    def test_a_bad_font_choice_is_refused(self):
        for pick in ('comic', 'concat', ''):
            with self.subTest(pick=pick):
                self.command('/ptrack font ' + pick)
                self.assertEqual(self.h.settings.font, 'game')
        self.assertIn('Usage: /ptrack font <normal | outline | game>', self.h.messages)

    def test_a_missing_game_font_is_said_once_and_falls_back(self):
        h = Harness()
        h.start_main()
        for text in ('/ptrack theme classic', '/ptrack font game'):
            h.dispatch('command', command=text, blocked=False)
        for _ in range(3):
            h.dispatch('d3d_present')
        said = [m for m in h.messages if m.startswith('Game font:')]
        self.assertEqual(said, ['Game font: the game folder was not found, using the normal font with an outline.'])


if __name__ == '__main__':
    unittest.main()
