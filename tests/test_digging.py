"""Digging packet regressions for hidden XP and the JST allowance boundary."""

import unittest

from support import Harness, packet


class DiggingTests(unittest.TestCase):
    def setUp(self):
        self.h = Harness('digging')
        self.h.state.zone = 100  # West Ronfaure
        self.h.state.day = '2026-10-08'
        self.h.module.reload()

    def dig(self):
        self.h.packet(0x02F, packet(u32={0x04: self.h.state.player_id}))

    def message(self, message, param=0):
        self.h.packet(0x02A, packet(
            u32={0x04: self.h.state.player_id, 0x08: param},
            u16={0x1A: message | 0x8000},
        ))

    def found(self, thrown=False):
        self.message(7267 if thrown else 6417, 17396)  # Little worm: 30 XP

    def nothing(self):
        self.h.packet(0x036, packet(
            u32={0x04: self.h.state.player_id},
            u16={0x0A: 7269 | 0x8000},
        ))

    def advance_day(self):
        self.h.state.day = '2026-10-09'
        self.h.state.now += 3
        self.h.state.clock += 3

    def set_count(self, count):
        self.h.command('set', [str(count)])

    def wing(self):
        return self.h.data['wing.lua'][self.h.state.player_name]

    def daily(self):
        return self.h.data['dig_daily.lua'][self.h.state.player_name]

    def state(self):
        return self.h.get_upvalue('pd')

    def test_first_observed_level_up_preserves_possible_carried_xp(self):
        self.dig()
        self.found()
        self.message(7354, 1)  # Wing level-up: cache offset + 5

        wing = self.wing()
        self.assertEqual((wing.level, wing.lo, wing.hi), (1, 0, 29))
        self.assertTrue(wing.calibrated)
        # A player starting at 150 XP carries 25 after 150 + 30 - 155.
        self.assertLessEqual(wing.lo, 25)
        self.assertGreaterEqual(wing.hi, 25)

        self.h.module.reload()
        self.h.state.x += 5
        self.dig()
        self.found()
        self.assertEqual((self.wing().lo, self.wing().hi), (30, 59))

    def test_known_level_up_retains_accumulated_xp(self):
        self.h.command('skill', ['0'])
        for _ in range(6):
            self.h.state.x += 5
            self.dig()
            self.found()
        self.message(7354, 1)

        self.assertEqual((self.wing().level, self.wing().lo, self.wing().hi), (1, 25, 29))

    def test_level_up_without_observed_find_does_not_claim_exact_xp(self):
        self.message(7354, 1)

        self.assertEqual((self.wing().lo, self.wing().hi), (0, 219))
        self.assertFalse(self.wing().calibrated)

    def test_previous_day_find_never_uses_new_allowance(self):
        for thrown in (False, True):
            for frame_before_result in (False, True):
                with self.subTest(thrown=thrown, frame_before_result=frame_before_result):
                    self.setUp()
                    self.set_count(99)
                    self.dig()
                    self.advance_day()
                    if frame_before_result:
                        self.h.present()
                    self.found(thrown)

                    daily = self.daily()
                    self.assertEqual((daily.day, daily.finds, daily.thrown), ('2026-10-09', 0, 0))
                    self.assertIsNone(daily['items'][17396])
                    state = self.state()
                    self.assertEqual((state.session.found, state.session.xp), (1, 30))
                    self.assertFalse(state.limit_announced)
                    self.assertFalse(any('Daily limit reached' in message for message in self.h.messages))

    def test_new_day_dig_does_not_inherit_previous_days_cap(self):
        self.set_count(100)
        self.advance_day()
        self.dig()  # The packet arrives before the next frame resets the day.
        self.nothing()

        self.assertEqual(self.daily().finds, 0)
        self.assertEqual(self.state().session.after_cap, 0)
        self.assertFalse(self.state().limit_announced)

    def test_queued_digs_keep_their_own_day(self):
        self.set_count(99)
        self.dig()
        self.advance_day()
        self.h.state.x += 5
        self.dig()
        self.found()  # The result for yesterday's dig.
        self.found()  # The result for today's dig.

        self.assertEqual(self.daily().finds, 1)
        self.assertEqual(self.daily()['items'][17396], 1)
        self.assertEqual((self.state().session.found, self.state().session.xp), (2, 60))

    def test_a_dig_waiting_over_midnight_moves_into_the_new_session(self):
        # Otherwise its find would have no dig beside it and the hit rate could pass 100%.
        self.dig()
        self.found()
        self.h.state.x += 5
        self.dig()
        self.advance_day()
        self.h.present()
        self.assertEqual((self.state().session.digs, self.state().session.found), (1, 0))
        self.found()
        self.assertEqual((self.state().session.digs, self.state().session.found), (1, 1))

    def test_today_still_announces_its_own_cap(self):
        self.set_count(99)
        self.dig()
        self.found()

        self.assertEqual(self.daily().finds, 100)
        self.assertTrue(self.state().limit_announced)
        self.assertEqual(sum('Daily limit reached' in message for message in self.h.messages), 1)

    def test_throw_away_without_animation_is_still_recorded(self):
        self.found(thrown=True)

        self.assertEqual((self.daily().finds, self.daily().thrown), (1, 1))
        self.assertEqual(self.state().session.xp, 30)

    def test_expired_animation_does_not_match_unrelated_obtained_message(self):
        self.dig()
        self.h.state.clock += 11
        self.found()

        self.assertEqual((self.state().daily.finds, self.state().session.found), (0, 0))
        self.assertEqual(self.state().session.xp, 0)

    def test_weather_is_known_from_the_client_before_any_weather_packet(self):
        self.h.draw()

        self.assertIn('Clear', self.h.text)
        self.assertFalse(any('Weather unknown' in text for text in self.h.text))


    def pool(self):
        """The Possible Finds table as {group: {item: odds text}}, with the whole table under None."""
        self.h.messages.clear()
        self.h.command('pool')
        groups = {}
        for line in self.h.messages[1:]:
            label = None
            if '): ' in line:
                label, line = line.split('): ', 1)
            groups[label] = dict(entry.rsplit(' ', 1) for entry in line.split(', '))
        return groups

    def test_checkboxes_add_each_abilitys_finds_to_the_odds(self):
        # 30% of finds go to one ability. Two roll in a random order: 0.3 * (1 + 0.7) / 2 each.
        self.assertEqual(list(self.pool()), [None])
        self.h.state.click = 'Burrow##pd_burrow'
        self.h.draw()
        self.assertTrue(self.h.settings.dig_burrow)
        self.assertEqual(list(self.pool()), ['Regular (70%', 'Burrow (30%'])
        self.h.state.click = 'Bore##pd_bore'
        self.h.draw()
        self.assertEqual(list(self.pool()), ['Regular (49%', 'Burrow (25.5%', 'Bore (25.5%'])
        self.h.state.click = None
        self.h.draw()
        for text in ('Regular', 'Burrow', 'Bore', '49%', '25.5%'):
            self.assertIn(text, self.h.text)
        self.assertEqual(self.h.checkboxes[-2:], [('Burrow##pd_burrow', True), ('Bore##pd_bore', True)])

    def test_commands_toggle_the_same_settings_as_the_checkboxes(self):
        for name in ('burrow', 'bore'):
            self.assertTrue(self.h.command(name))
            self.assertTrue(self.h.settings['dig_' + name])
            self.assertTrue(self.h.command(name))
            self.assertFalse(self.h.settings['dig_' + name])

    def test_odds_add_up_to_everything_in_every_zone_rank_and_time(self):
        self.h.settings.dig_burrow = self.h.settings.dig_bore = True
        zones = list(self.h.load('digdata').zones.keys())
        self.assertEqual(len(zones), 26)
        find_pool = self.h.get_upvalue('find_pool')
        for zone in zones:
            self.h.state.zone = zone
            for hours in (0, 12):
                self.h.state.now = 1791468000 + hours * 144
                for rank in range(11):
                    with self.subTest(zone=zone, rank=rank, hours=hours):
                        pool = find_pool(rank)
                        self.assertEqual(len(pool.groups), 3)
                        self.assertAlmostEqual(sum(row.odds for group in pool.groups.values()
                                                   for row in group.rows.values()), 100)
                        self.assertTrue(30 <= pool.avg_xp <= 100)

    def find_xp(self, zone, item):
        self.h.state.zone = zone
        zone_data = self.h.load('digdata').zones[zone]
        before = self.state().session.xp
        self.dig()
        self.message(zone_data.msg.obtained, item)
        return self.state().session.xp - before

    def test_ability_finds_give_their_own_rank_of_experience(self):
        # Platinum Beastcoin is only in Batallia's Burrow table, as Adept. It counts even if Burrow isn't ticked.
        for ticked in (False, True):
            self.h.settings.dig_burrow = ticked
            self.h.state.x += 5
            self.assertEqual(self.find_xp(105, 751), 80)

    def test_experience_is_a_range_when_the_source_of_a_find_is_unknown(self):
        # Ebony Log in Wajaom is Craftsman (65 XP) in the zone's table and Journeyman (60 XP) in Burrow's.
        self.h.command('skill', ['50'])
        self.h.command('xp', ['reset'])
        high = self.wing().hi
        self.find_xp(51, 702)
        self.assertEqual((self.wing().lo, self.wing().hi), (65, high + 65))
        self.h.settings.dig_burrow = True
        self.h.state.x += 5
        self.find_xp(51, 702)
        self.assertEqual(self.wing().lo, 125)


if __name__ == '__main__':
    unittest.main()
