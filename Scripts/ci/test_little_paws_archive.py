import copy
import importlib.util
import unittest
from pathlib import Path

spec = importlib.util.spec_from_file_location("little_paws_archive", Path(__file__).with_name("verify-little-paws-archive.py"))
archive = importlib.util.module_from_spec(spec)
spec.loader.exec_module(archive)


class LittlePawsArchiveTests(unittest.TestCase):
    def setUp(self):
        self.info = {
            "CFBundleIdentifier": "uk.co.kylescudder.littlepaws", "CFBundleDisplayName": "Little Paws",
            "CFBundleVersion": "42.2", "ITSAppUsesNonExemptEncryption": False, "UIDeviceFamily": [1, 2],
            "UISupportedInterfaceOrientations": ["UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"],
            "UISupportedInterfaceOrientations~ipad": ["UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"],
            "CFBundleIcons": {"CFBundlePrimaryIcon": {"CFBundleIconName": "AppIcon"}},
        }

    def test_accepts_release_archive(self):
        archive.verify(self.info, "42.2")

    def test_rejects_stale_version(self):
        with self.assertRaises(ValueError): archive.verify(self.info, "42.3")

    def test_rejects_wrong_bundle(self):
        self.info["CFBundleIdentifier"] = "another.app"
        with self.assertRaises(ValueError): archive.verify(self.info, "42.2")

    def test_rejects_portrait_on_either_device_family(self):
        for key in ("UISupportedInterfaceOrientations", "UISupportedInterfaceOrientations~ipad"):
            info = copy.deepcopy(self.info)
            info[key].append("UIInterfaceOrientationPortrait")
            with self.assertRaises(ValueError): archive.verify(info, "42.2")

    def test_rejects_telemetry_config(self):
        self.info["POSTHOG_PROJECT_TOKEN"] = "synthetic"
        with self.assertRaises(ValueError): archive.verify(self.info, "42.2")

    def test_rejects_missing_icon(self):
        del self.info["CFBundleIcons"]
        with self.assertRaises(ValueError): archive.verify(self.info, "42.2")
