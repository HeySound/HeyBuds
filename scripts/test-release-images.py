#!/usr/bin/env python3
"""Check release notes, independent ownership and exact public download destinations."""
from pathlib import Path
import unittest
from release_images import (BUDS_IMAGES, CLASSIC, CLASSIC_MODELS, CLASSIC_TAG, CLASSIC_URL,
                            HELPER, HELPER_PAGE, MODERN, RELEASES, SPEAKER, verify_classic_notes,
                            build_info, bundled_helper, release_owner, verify_modern_links,
                            verify_modern_notes, verify_notes)


class SuiteNotes(unittest.TestCase):
    def setUp(self):
        self.buds = '<!-- heysound:v1 {"product":"heybuds","version":"2.0","build":2000,"config":"buds-v1","asset":"HeyBuds-arm64.dmg"} -->'
        self.speaker = '<!-- heysound:v1 {"product":"heyspeaker","version":"0.3","build":4,"config":"speaker-v1","asset":"HeySpeaker-arm64.dmg"} -->'
        self.links = [f'[{name}](https://github.com/HeySound/HeyBuds/releases/download/v2.0/{name})'
                      for name in BUDS_IMAGES]
        self.links.append(f'[Speaker](https://github.com/HeySound/HeySpeaker/releases/download/v0.3/{SPEAKER})')
        self.notes = '\n'.join(self.links + [self.buds])
        self.speaker_notes = '\n'.join(self.links[-1:] + [self.speaker])

    def test_original_feed_only_for_pre_transfer_builds(self):
        for build in (31, 1000, 1402):
            self.assertEqual(release_owner(build), 'abaichuan1017')
        for build in (32, 33, 999, 2000, 2001, 2002, 2003, 2100):
            self.assertEqual(release_owner(build), 'HeySound')

    def test_each_release_has_its_own_profile(self):
        verify_notes(self.notes)
        verify_notes(self.notes.replace('\n', '\r\n'))
        verify_notes(self.speaker_notes, speaker=True)
        verify_notes(self.speaker_notes + '\n' + self.links[2], speaker=True)

    def test_missing_or_mismatched_profile_stops_setup(self):
        for text in (self.notes.replace(self.buds, ''), self.notes + '\n' + self.buds,
                     self.notes + '\n ' + self.speaker, self.notes.replace('buds-v1', 'speaker-v1'),
                     self.notes.replace('"build":2000', '"build":2,"build":2000'),
                     self.notes.replace('"asset":"' + MODERN, '"asset":"' + HELPER),
                     self.notes.replace('heysound:v1', 'heysound:v2')):
            with self.subTest(text=text), self.assertRaises(ValueError):
                verify_notes(text)

    def test_wrong_speaker_repository_or_version(self):
        for text in (self.speaker_notes.replace(self.speaker, self.buds),
                     self.speaker_notes.replace('HeySound/HeySpeaker', 'HeySound/HeyBuds'),
                     self.speaker_notes.replace('"build":4', '"build":2'),
                     self.speaker_notes.replace('v0.3', 'v0.2')):
            with self.subTest(text=text), self.assertRaises(ValueError):
                verify_notes(text, speaker=True)

    def test_misdirected_and_reordered_links(self):
        for text in (self.notes.replace(CLASSIC, MODERN), self.notes.replace(SPEAKER, HELPER),
                     self.notes.replace('download/v2.0', 'download/latest'),
                     self.notes.replace('HeySound/HeyBuds', 'abaichuan1017/HeyBuds'),
                     self.notes.replace('HeySpeaker/releases/download/v0.3', 'HeyBuds/releases/download/v2.0'),
                     '\n'.join(list(reversed(self.links)) + [self.buds])):
            with self.subTest(text=text), self.assertRaises(ValueError):
                verify_notes(text)


class StandaloneNotes(unittest.TestCase):
    def setUp(self):
        root = Path(__file__).resolve().parents[1]
        self.info = build_info(root)
        self.tag = 'v' + self.info['CFBundleShortVersionString']
        guide = (root / 'docs/RELEASING.md').read_text(encoding='utf-8')
        self.marker, = [line for line in guide.splitlines() if line.startswith('<!-- heysound:')]
        self.link = f'{RELEASES}/download/{self.tag}/{MODERN}'
        self.old_classic = f'{RELEASES}/download/v2.0/{CLASSIC}'
        self.classic = f'{RELEASES}/download/classic-v1.0.1/{CLASSIC}'
        self.notes = '\n'.join([self.link, self.classic, HELPER_PAGE, self.marker])

    def test_setup_protocol_does_not_require_a_bundled_helper(self):
        self.assertEqual(self.info['HeyBudsSetupVersion'], 1)
        self.assertFalse(bundled_helper(self.info))
        for build in (31, 32, 33, 1307, 1400, 1402, 2000, 2001, 2002, 2003, 2100):
            with self.subTest(build=build):
                self.assertEqual(bundled_helper({'CFBundleVersion': str(build)}), build in (1400, 1402, 2000))

    def test_guide_matches_application(self):
        verify_modern_notes(self.notes, self.tag, self.info)
        verify_modern_notes(self.notes.replace('\n', '\r\n'), self.tag, self.info)
        root = Path(__file__).resolve().parents[1]
        for filename in ('README.md', 'README_EN.md'):
            readme = (root / filename).read_text(encoding='utf-8')
            verify_modern_links(readme, self.tag, readme=True)
            for text in (readme.replace(self.classic, self.old_classic),
                         readme.replace(CLASSIC_MODELS, CLASSIC_MODELS.replace('1.0.1', '1.0'))):
                with self.subTest(filename=filename, text=text), self.assertRaises(ValueError):
                    verify_modern_links(text, self.tag, readme=True)

    def test_previous_release_keeps_the_shared_classic_download(self):
        old = {'CFBundleShortVersionString': '2.0.2', 'CFBundleVersion': '2002'}
        marker = '<!-- heysound:v1 {"product":"heybuds","version":"2.0.2","build":2002,"config":"buds-v1","asset":"HeyBuds-arm64.dmg"} -->'
        notes = '\n'.join([f'{RELEASES}/download/v2.0.2/{MODERN}', self.old_classic, HELPER_PAGE, marker])
        verify_modern_notes(notes, 'v2.0.2', old)
        with self.assertRaises(ValueError):
            verify_modern_notes(notes.replace(self.old_classic, self.classic), 'v2.0.2', old)

    def test_classic_has_its_own_release_and_no_setup_profile(self):
        self.assertEqual(CLASSIC_URL, self.classic)
        notes = f'[下载]({self.classic})\n[Download]({self.classic})'
        verify_classic_notes(notes, CLASSIC_TAG)
        with self.assertRaises(ValueError):
            verify_classic_notes(notes, self.tag)
        for text in ('', self.old_classic, self.link, notes + '\n' + self.old_classic,
                     notes + '\n' + HELPER_PAGE, notes + '\n' + self.marker):
            with self.subTest(text=text), self.assertRaises(ValueError):
                verify_classic_notes(text, CLASSIC_TAG)

    def test_wrong_links_or_markers_are_rejected(self):
        for text in (self.notes.replace(self.marker, ''), self.notes + '\n' + self.marker,
                     self.notes.replace('buds-v1', 'speaker-v1'), self.notes.replace(self.link, ''),
                     self.notes.replace('"build":', '"build":1,"build":'),
                     self.notes.replace('"build":' + self.info['CFBundleVersion'], '"build":2000'),
                     self.notes.replace(HELPER_PAGE, f'{RELEASES}/download/{self.tag}/{HELPER}'),
                     self.notes + f'\n{RELEASES}/download/v2.0/{HELPER}',
                     self.notes.replace(self.classic, ''), self.notes.replace(self.classic, self.old_classic),
                     self.notes + '\n' + self.old_classic,
                     self.notes.replace(self.classic, f'{RELEASES}/download/{self.tag}/{CLASSIC}')):
            with self.subTest(text=text), self.assertRaises(ValueError):
                verify_modern_notes(text, self.tag, self.info)
        with self.assertRaises(ValueError):
            verify_modern_links(self.notes.replace(self.classic, ''), self.tag, readme=True)


if __name__ == '__main__':
    unittest.main()
