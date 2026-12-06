import unittest
from check_godot_log import verify


class TranscriptTests(unittest.TestCase):
    def test_actual_profile_prefix_and_other_verification_prefix(self):
        verify("Godot Engine v4.6.3\n\nPASS: create local profile, enter playable garden\n", 0)
        verify("Godot Engine\nPASS updater: signatures and rollback\n", 0)

    def test_success_line_cannot_hide_failure(self):
        for text, code in [("PASS: profile\n", 1), ("PASS: profile\nSCRIPT ERROR: broken\n", 0),
                           ("ERROR: missing resource\nPASS vault\n", 0), ("prefix PASS: not a result\n", 0),
                           ("Godot Engine v4.6.3\n", 0)]:
            with self.subTest(text=text, code=code), self.assertRaises(ValueError):
                verify(text, code)
