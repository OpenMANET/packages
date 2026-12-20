"""Run with the native UCI CLI or set UCI_BINARY to a cross-compiled wrapper."""

import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


MIGRATION = (
    Path(__file__).resolve().parents[1]
    / "files/etc/uci-defaults/99-openmanet-batman-halow-forwarding"
)
UCI = os.environ.get("UCI_BINARY") or shutil.which("uci")
FORWARDING = "mesh11sd.mesh_params.mesh_fwding"

MESH11SD = """\
config mesh11sd 'setup'
    option enabled '0'
config mesh11sd 'mesh_params'
    option mesh_fwding '1'
    option mesh_nolearn '1'
    option mesh_gate_announcements '1'
"""
WIRELESS = """\
config wifi-device 'radio2'
    option type 'morse'
    option band 's1g'
config wifi-iface
    option device 'radio2'
    option mode 'mesh'
    list network 'batmesh0'
"""
NETWORK = """\
config interface 'bat0'
    option proto 'batadv'
config interface 'batmesh0'
    option proto 'batadv_hardif'
    option master 'bat0'
config interface 'ahwlan'
    option proto 'static'
"""
STANDALONE_MESH = """\
config wifi-iface
    option device 'radio2'
    option mode 'mesh'
    option network 'ahwlan'
"""


@unittest.skipUnless(UCI, "requires UCI (set UCI_BINARY for a cross-compiled wrapper)")
class BatmanHalowForwardingTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        root = Path(directory.name)
        self.config = root / "config"
        self.config.mkdir()
        savedir = root / "changes"
        savedir.mkdir()
        executable = root / "uci"
        executable.write_text(
            '#!/bin/sh\nexec "$TEST_UCI" -c "$TEST_CONFIG" -t "$TEST_CHANGES" "$@"\n'
        )
        executable.chmod(0o755)
        self.env = dict(
            os.environ, PATH=f"{root}:{os.environ['PATH']}", TEST_UCI=UCI,
            TEST_CONFIG=str(self.config), TEST_CHANGES=str(savedir),
        )

    def seed(self, wireless=WIRELESS, network=NETWORK, mesh11sd=MESH11SD):
        (self.config / "mesh11sd").write_text(mesh11sd)
        (self.config / "wireless").write_text(wireless)
        (self.config / "network").write_text(network)

    def uci(self, *args):
        return subprocess.check_output(["uci", *args], env=self.env, text=True).strip()

    def run_migration(self, expected_status=0):
        result = subprocess.run(["sh", str(MIGRATION)], env=self.env, check=False)
        self.assertEqual(result.returncode, expected_status)

    def snapshot(self):
        return {path.name: path.read_bytes() for path in self.config.iterdir()}

    def test_updates_only_forwarding_and_is_idempotent(self):
        self.seed()
        before = self.snapshot()
        expected = self.uci("show", "mesh11sd").replace(
            f"{FORWARDING}='1'", f"{FORWARDING}='0'"
        )
        self.run_migration()
        self.assertEqual(self.uci("show", "mesh11sd"), expected)
        after = self.snapshot()
        self.assertEqual(after["network"], before["network"])
        self.assertEqual(after["wireless"], before["wireless"])
        self.assertEqual(self.uci("changes", "mesh11sd"), "")
        self.run_migration()
        self.assertEqual(self.snapshot(), after)

    def test_standalone_2g_mesh_uses_its_own_setting(self):
        other_radio = """\
config wifi-device 'radio0'
    option type 'mac80211'
    option band '2g'
"""
        self.seed(
            WIRELESS + other_radio + STANDALONE_MESH.replace("radio2", "radio0")
            + "    option mesh_fwding '1'\n"
        )
        self.run_migration()
        self.assertEqual(self.uci("get", FORWARDING), "0")
        self.assertEqual(self.uci("get", "wireless.@wifi-iface[1].mesh_fwding"), "1")

    def test_unconfirmed_or_mixed_config_is_untouched(self):
        for name, wireless, network in (
            ("standalone", WIRELESS.replace("'batmesh0'", "'ahwlan'"), NETWORK),
            ("mixed", WIRELESS + STANDALONE_MESH, NETWORK),
            ("disabled standalone in mixed mesh",
             WIRELESS + STANDALONE_MESH + "    option disabled '1'\n", NETWORK),
            ("disabled iface", WIRELESS + "    option disabled '1'\n", NETWORK),
            ("disabled radio", WIRELESS.replace(
                "    option band 's1g'", "    option band 's1g'\n    option disabled 'true'"
            ), NETWORK),
            ("multiple networks", WIRELESS + "    list network 'ahwlan'\n", NETWORK),
            ("AP", WIRELESS.replace("mode 'mesh'", "mode 'ap'"), NETWORK),
            ("missing master", WIRELESS, NETWORK.replace("master 'bat0'", "master 'missing'")),
            ("inactive hardif", WIRELESS, NETWORK.replace(
                "master 'bat0'", "master 'bat0'\n    option auto '0'"
            )),
        ):
            with self.subTest(name=name):
                self.seed(wireless, network)
                before = self.snapshot()
                self.run_migration()
                self.assertEqual(self.snapshot(), before)

    def test_missing_forwarding_option_is_untouched(self):
        self.seed(mesh11sd=MESH11SD.replace("    option mesh_fwding '1'\n", ""))
        before = self.snapshot()
        self.run_migration()
        self.assertEqual(self.snapshot(), before)

    def test_leaves_staged_changes_for_retry(self):
        self.seed()
        self.uci("set", "mesh11sd.mesh_params.mesh_nolearn=0")
        before = self.snapshot()
        changes = self.uci("changes", "mesh11sd")
        self.run_migration(expected_status=1)
        self.assertEqual(self.snapshot(), before)
        self.assertEqual(self.uci("changes", "mesh11sd"), changes)
        self.uci("revert", "mesh11sd")
        self.run_migration()
        self.assertEqual(self.uci("get", FORWARDING), "0")


if __name__ == "__main__":
    unittest.main()
