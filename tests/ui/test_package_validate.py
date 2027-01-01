"""package_mpc.py's validator rule: no ERROR, and no WARN beyond the accepted design-guide notes."""
import os
import sys
import unittest

sys.dont_write_bytecode = True
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "scripts"))

import package_mpc  # noqa: E402

ACCEPTED = [
    'WARN   Tab "PULSE1": Q-Link rectangle 4 sits unevenly around its controls (gaps left 24, top 6, right 8, bottom 6 px); give it the same gap on every side',
    "WARN   TUI.json: 76 labels with text smaller than 22 px (15.7, 17.1): too small to read on the MPC at arm's length",
    "WARN   TUI.json: 55 controls smaller than 48 x 48 px, too small to hit reliably with a finger: Button x (122 x 40)",
]


class ValidatorRuleTest(unittest.TestCase):
    def test_accepts_ok_lines_and_the_design_guide_notes(self):
        package_mpc.check_validator_output("\n".join(["OK     plugin.json: fields"] + ACCEPTED))

    def test_rejects_any_error(self):
        with self.assertRaises(package_mpc.Fail):
            package_mpc.check_validator_output("\n".join(ACCEPTED + ["ERROR  file64: not found"]))

    def test_rejects_other_warnings(self):
        for line in ('WARN   TUI.json: text labels "Mute" will be blank: a Label draws nothing while its handle is invalid.',
                     "WARN   TUI.json: 48 captions or pictures placed over a button take its taps",
                     "WARN   file64: requires GLIBC_2.38; older MPC firmware (glibc 2.36) will not load it",
                     "WARN   TUI.json: 76 labels with text smaller than 22 px"):   # cut short: must not match loosely
            with self.subTest(line=line):
                with self.assertRaises(package_mpc.Fail):
                    package_mpc.check_validator_output(line)


if __name__ == "__main__":
    unittest.main()
