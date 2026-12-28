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
PY
flutter pub get
# Run a new process for the second visit. Check the real path_provider file
# before opening the production home screen again.
for resume in false true; do
  flutter test --no-pub -d macos --dart-define="UNAI_RESUME=$resume" \
    --reporter expanded integration_test/lesson_test.dart
done
