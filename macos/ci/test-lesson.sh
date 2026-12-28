#!/usr/bin/env bash
# Run only on a disposable Mac. Build the test host from a temporary copy,
# leaving the production dependency lock and release target unchanged.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_OS:-}" == macOS ]]
checkout=$(mktemp -d "$RUNNER_TEMP/unai-lesson.XXXXXX")
git archive HEAD | tar -x -C "$checkout"
cd "$checkout"
mkdir -p integration_test
cp macos/ci/lesson_test.dart.in integration_test/lesson_test.dart
python3 - <<'PY'
from pathlib import Path
pubspec = Path("pubspec.yaml")
text = pubspec.read_text()
assert text.count("dev_dependencies:\n") == 1
pubspec.write_text(text.replace("dev_dependencies:\n",
    "dev_dependencies:\n  integration_test:\n    sdk: flutter\n"))
# Keep this ad hoc test binary's container separate from the distribution app.
identity = Path("macos/Runner/Configs/AppInfo.xcconfig")
base = "de.khonager.unai.macos.dev"
assert identity.read_text().count(base) == 1
identity.write_text(identity.read_text().replace(base, base + ".lessoncheck"))
PY
flutter pub get
flutter analyze --no-pub integration_test/lesson_test.dart
# A new ad hoc signature on every test process can prompt for permission
# to access the previous app container. Launch the same test build twice.
flutter build macos --debug --no-pub --target=integration_test/lesson_test.dart
python3 - <<'PY'
import os
from pathlib import Path
import subprocess

exe = Path("build/macos/Build/Products/Debug/UNAI.app/Contents/MacOS/UNAI")
for phase in ("save", "resume"):
    proc = subprocess.run([str(exe)], env={**os.environ, "UNAI_LESSON_PHASE": phase},
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                          timeout=360, text=True)
    for line in proc.stdout.splitlines():
        if "UNAI " in line or "TestFailure" in line or "Expected:" in line or "Actual:" in line or "Missing " in line:
            print(line[:220], flush=True)
    proc.check_returncode()
    if f"UNAI native {phase} passed" not in proc.stdout:
        raise SystemExit(f"Missing {phase} test confirmation")
PY
