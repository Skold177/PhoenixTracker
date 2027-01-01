import unittest

from support import Harness

ITEM = 0x33
MONSTER = 0x34
LUGWORM = 17395


class CatchPoolTests(unittest.TestCase):
    def setUp(self):
        h = Harness()
        # The harness stubs the catch pool for the other tests.
        h.lua.execute('package.preload.catchpool = nil; package.loaded.catchpool = nil')
        self.h = h
        self.pool = h.load('catchpool')
        self.data = h.load('fishdata')

    def build(self, zone, **extra):
        ctx = self.h.lua.table(zone=zone, bait_id=LUGWORM, rod_id=17391, skill=50,
                               has_key_item=self.h.lua.eval('function() return false end'), **extra)
        return self.pool.build(ctx)

    def rows(self, pool, kind):
        return {row.name: row for row in pool[kind].values()}

    def test_quest_items_are_listed_without_odds(self):
        for zone, name in ((240, 'Ripped cap'), (250, 'Ripped cap'), (53, 'Hydrogauge'), (176, 'Damp Scroll')):
            with self.subTest(zone=zone):
                row = self.rows(self.build(zone), ITEM)[name]
                self.assertEqual(row.note, 'quest')
                self.assertIsNone(row.odds)

    def test_the_damp_scroll_is_only_listed_in_its_pond(self):
        for area in self.data.areas[176].values():
            if area.type != 1:
                continue
            with self.subTest(area=area.id):
                items = self.rows(self.build(176, x=area.x, y=area.y, z=area.z), ITEM)
                self.assertEqual('Damp Scroll' in items, area.id == 2)

    def test_the_kraken_is_a_quest_catch_and_the_manta_is_gone(self):
        self.assertEqual(self.rows(self.build(126), MONSTER)['Kraken'].note, 'quest')
        self.assertNotIn('Devil Manta', self.rows(self.build(113), MONSTER))


if __name__ == '__main__':
    unittest.main()
