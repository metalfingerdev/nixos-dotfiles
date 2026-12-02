"""Run: python3 -m unittest test_windows_keys   (from modules/system/bluetooth). No root, no Windows: a made-up export and folder."""
import os
import tempfile
import unittest

import windows_keys as W

EXPORT = r'''Windows Registry Editor Version 5.00

[\ControlSet001\Services\BTHPORT\Parameters\Keys]

[\ControlSet001\Services\BTHPORT\Parameters\Keys\0c7a15aabbcc]
"611000000f0c"=hex(3):00,11,22,33,44,55,66,77,88,99,aa,bb,cc,dd,ee,ff
"3cb0edeab997"=hex(3):01,02,03,04,05,06,07,08,09,0a,0b,0c,0d,0e,\
  0f,10
"MasterIRK"=hex(3):ff,ff

[\ControlSet001\Services\BTHPORT\Parameters\Keys\0c7a15aabbcc\e99aa12a3109]
"LTK"=hex(3):00,00
'''

INFO = """[General]
Name=Sonic
Trusted=true

[LinkKey]
Key=AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
Type=4
PINLength=0
"""


class Parse(unittest.TestCase):
    def test_classic_keys_by_adapter_and_device(self):
        keys, skipped = W.parse_reg(EXPORT)
        self.assertEqual(keys, {"0C:7A:15:AA:BB:CC": {"61:10:00:00:0F:0C": "00112233445566778899AABBCCDDEEFF",
                                                       "3C:B0:ED:EA:B9:97": "0102030405060708090A0B0C0D0E0F10"}})
        self.assertEqual(skipped, [("0C:7A:15:AA:BB:CC", "E9:9A:A1:2A:31:09")])

    def test_nothing(self):
        self.assertEqual(W.parse_reg(""), ({}, []))


class Apply(unittest.TestCase):
    def test_puts_the_key_backs_up_and_skips_the_rest(self):
        with tempfile.TemporaryDirectory() as root:
            dev = os.path.join(root, "0C:7A:15:AA:BB:CC", "61:10:00:00:0F:0C")
            os.makedirs(dev)
            with open(os.path.join(dev, "info"), "w") as f:
                f.write(INFO)
            keys, _ = W.parse_reg(EXPORT)
            done = dict(((d, w) for _, d, w in W.apply(keys, root)))
            self.assertEqual(done["61:10:00:00:0F:0C"], "now uses Windows' key")
            self.assertEqual(done["3C:B0:ED:EA:B9:97"], "not paired in Linux: skipped")
            with open(os.path.join(dev, "info")) as f:
                text = f.read()
            self.assertIn("Key=00112233445566778899AABBCCDDEEFF", text)
            self.assertIn("Type=4", text)
            self.assertIn("Name=Sonic", text)
            with open(os.path.join(dev, "info.before-windows")) as f:
                self.assertEqual(f.read(), INFO)
            # again: nothing changes
            done = dict(((d, w) for _, d, w in W.apply(keys, root)))
            self.assertEqual(done["61:10:00:00:0F:0C"], "already the same")

    def test_no_link_key_section_is_left_alone(self):
        self.assertIsNone(W.put_link_key("[General]\nName=x\n", "00" * 16))


if __name__ == "__main__":
    unittest.main()
