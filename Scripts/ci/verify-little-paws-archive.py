"""Little Paws release hook. Run against the archive that will be exported."""
import os
import plistlib
from pathlib import Path


def verify(info, version):
    expected = {
        "CFBundleIdentifier": "uk.co.kylescudder.littlepaws",
        "CFBundleDisplayName": "Little Paws",
        "CFBundleVersion": version,
        "ITSAppUsesNonExemptEncryption": False,
        "UIDeviceFamily": [1, 2],
    }
    for key, value in expected.items():
        if info.get(key) != value:
            raise ValueError(f"Archived {key} does not match the release configuration")
    landscape = {"UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"}
    for key in ("UISupportedInterfaceOrientations", "UISupportedInterfaceOrientations~ipad"):
        if set(info.get(key, [])) != landscape:
            raise ValueError(f"Archived {key} must allow landscape only")
    for key in ("API_URL", "POWERSYNC_URL", "POSTHOG_PROJECT_TOKEN", "POSTHOG_HOST"):
        if info.get(key):
            raise ValueError(f"Offline game unexpectedly contains {key}")
    if not info.get("CFBundleIcons", {}).get("CFBundlePrimaryIcon", {}).get("CFBundleIconName"):
        raise ValueError("Archive has no primary app icon")


if __name__ == "__main__":
    app = Path(os.environ["ARCHIVE_PATH"]) / "Products/Applications/LittlePaws.app"
    with (app / "Info.plist").open("rb") as source:
        verify(plistlib.load(source), os.environ["BUILD_NUMBER"])
    if list(app.glob("PlugIns/*.appex")):
        raise SystemExit("Little Paws must not contain an unexpected extension")
    print("Archived Little Paws identity, version, icon, offline configuration and landscape orientation: OK")
