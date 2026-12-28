"""Release policy for the ARM64 APK, independent of Play Protect."""
import hashlib
import re
import sys
from pathlib import Path
from zipfile import ZipFile

# These are the exact program binaries from the official Godot 4.7.2
# android_release.apk. Re-evaluate when upgrading the pinned engine.
GODOT_BINARIES = {
    "classes.dex": "6d3e2153f6aced466ed6b97db92432f11cdc823f03d96e8403db3ac5feac4b20",
    "lib/arm64-v8a/libc++_shared.so": "c4c2fe5cbcb1fba0003a31fc7ab29a9bb12df6cc187ec45a806462540e83d93b",
    "lib/arm64-v8a/libgodot_android.so": "6b1cbfa830c7f6addec89bb5a4a444be53b3527472668fede03ca8637e040198",
}

def inspect_manifest(manifest):
    permissions = re.findall(r'E: uses-permission[^\n]*\n\s*A: android:name[^=]*="([^"]+)"', manifest)
    allowed = {"android.permission.INTERNET","android.permission.REQUEST_INSTALL_PACKAGES"}
    if set(permissions) != allowed or len(permissions) != manifest.count("E: uses-permission"):
        raise ValueError(f"Unexpected Android permissions {permissions}")
    if 'androidx.core.content.FileProvider' not in manifest or 'bd.citycoach.dhaka.fileprovider' not in manifest:
        raise ValueError("Missing Android file provider for the installer")
    for key in ("debuggable", "testOnly", "allowBackup", "usesCleartextTraffic"):
        for line in manifest.splitlines():
            if "A: android:" + key + "(" in line and not line.rstrip().endswith(")0x0"):
                raise ValueError(f"Unwanted release attribute {key}")
    if 'package="bd.citycoach.dhaka"' not in manifest:
        raise ValueError("Unexpected package identifier")

def inspect_apk(path):
    with ZipFile(path) as apk:
        names = apk.namelist()
        if len(names) != len(set(names)):
            raise ValueError("Duplicate file names in APK")
        binaries = {n for n in names if n.lower().endswith((".dex",".so",".apk",".jar",".aar"))}
        if binaries != GODOT_BINARIES.keys():
            raise ValueError(f"Unexpected Android code files {binaries ^ GODOT_BINARIES.keys()}")
        for name, expected in GODOT_BINARIES.items():
            if hashlib.sha256(apk.read(name)).hexdigest() != expected:
                raise ValueError(f"{name} differs from the pinned engine")

if __name__ == "__main__":
    inspect_manifest(Path(sys.argv[2]).read_text())
    inspect_apk(sys.argv[1])
    print("Permission check passed for network and user-confirmed installation. DEX and native libraries match Godot 4.7.2.")
