"""Check the Development archive layout and its extracted application."""
import plistlib
import re
import stat
import sys
import zipfile
from pathlib import Path


def require(condition, what):
    if not condition:
        raise ValueError(what)


archive, app = map(Path, sys.argv[1:3])
version, build = sys.argv[3:5]
require(app.name == "UNAI.app", "Unexpected bundle")
require(0 < archive.stat().st_size <= 512 * 1024**2, "Archive size")
with zipfile.ZipFile(archive) as package:
    files = package.infolist()
    require(0 < len(files) <= 8192, "Archive entry count")
    require(sum(f.file_size for f in files) <= 1024**3, "Unpacked size")
    names = set()
    for f in files:
        name = f.filename.rstrip("/")
        parts = name.split("/")
        require(name.lower() not in names, "Duplicate archive path")
        names.add(name.lower())
        require(name == app.name or name.startswith("UNAI.app/Contents/") or
                name == "UNAI.app/Contents", "Extra top-level content")
        require(len(parts) <= 48 and len(f.filename) <= 1024, "Long archive path")
        require(not f.extra and f.compress_type in (0, 8), "Unexpected ZIP metadata")
        for component in parts:
            require(re.fullmatch(r"[ -~]{1,255}", component) and
                    component == component.strip() and
                    not component.startswith("._") and component != "__MACOSX" and
                    not component.endswith(".") and not re.search(r"[:\\]", component),
                    "Unsupported archive path")
        if stat.S_ISLNK(f.external_attr >> 16):
            target = package.read(f).decode("ascii")
            require(parts[2] == "Frameworks" and parts[3].endswith(".framework"),
                    "Link outside a framework")
            require((len(parts) == 6 and parts[4:] == ["Versions", "Current"] and
                     re.fullmatch("[A-Z0-9]+", target)) or
                    (len(parts) == 5 and target == "Versions/Current/" + parts[4]),
                    "Unexpected framework link")

info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
for key, expected in {
    "CFBundleIdentifier": "de.khonager.unai.macos.dev",
    "CFBundleExecutable": "UNAI",
    "CFBundleShortVersionString": version,
    "CFBundleVersion": build,
    "CFBundlePackageType": "APPL",
}.items():
    require(info[key] == expected, key)
rights = plistlib.loads((app.parent / "entitlements.plist").read_bytes())
for key in ["app-sandbox", "network.client", "files.user-selected.read-only"]:
    require(rights.get("com.apple.security." + key) is True, key)
for key in ["cs.allow-jit", "network.server", "get-task-allow",
            "files.user-selected.read-write"]:
    require(not rights.get("com.apple.security." + key), key)
print("Verified UNAI.app, release sandbox, version", version, "build", build,
      "and", len(files), "archive entries")
