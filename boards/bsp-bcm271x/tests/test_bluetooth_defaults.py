import configparser
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / "files/uci-defaults/50_openmanet_bluetooth"


class BluetoothDefaultsTest(unittest.TestCase):
    def apply_defaults(self, initial):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            config = root / "etc/bluetooth/main.conf"
            config.parent.mkdir(parents=True)
            config.write_text(initial)
            config.chmod(0o640)
            def apply():
                subprocess.run(["sh", str(SCRIPT)], check=True,
                               env={**os.environ, "IPKG_INSTROOT": directory})
            apply()
            first = config.stat()
            apply()
            self.assertEqual(config.stat().st_ino, first.st_ino)
            self.assertEqual(config.stat().st_mode & 0o777, 0o640)
            self.assertEqual(list(config.parent.iterdir()), [config])
            updated = config.read_text()
            parsed = configparser.ConfigParser()
            parsed.read_string(updated)
            self.assertTrue(parsed.getboolean("General", "Experimental"))
            self.assertFalse(parsed.getboolean("Policy", "AutoEnable"))
            self.assertEqual(parsed.getint("Policy", "ReconnectAttempts"), 0)
            return updated

    def test_stock_defaults(self):
        self.apply_defaults("[General]\n#Experimental = false\n[Policy]\n"
                            "#AutoEnable=true\n#ReconnectAttempts=7\n")

    def test_upgrade_preserves_unrelated_options_and_comments(self):
        updated = self.apply_defaults("[General]\n# headset configuration\nName = Lab Pi\n"
                                      "Experimental = false\n[Policy]\nAutoEnable = true\n"
                                      "ReconnectAttempts=7\nReconnectIntervals=2,4\n"
                                      "[Other]\nExperimental=false\nAutoEnable=true\n")
        for line in ("# headset configuration", "Name = Lab Pi", "ReconnectIntervals=2,4",
                     "[Other]\nExperimental=false\nAutoEnable=true"):
            self.assertIn(line, updated)

    def test_missing_sections(self):
        self.apply_defaults("[BR]\nPageScanType=interlaced\n")


if __name__ == "__main__":
    unittest.main()
