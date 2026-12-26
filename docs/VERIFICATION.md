# Dart essentials verification

This milestone uses Flutter 3.50.1 and Dart 3.14.0. The package version is `0.2.0+2` and the Linux preview is `0.2.0-dev.2`.

## Repeat the automated checks

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub -j 1 -r expanded
flutter build linux --no-pub --release
```

Analysis was clean and all 34 tests passed. The suite includes the existing source exercises and importers. A tablet layout test starts at `UnaiApp`, works through all five guided expressions and blank rebuilds, completes the five review problems and opens the offline project. Phone tests cover a wrong answer, escalating hints, a failed save and retry, resuming from the path and clearing the editor before reconstruction.

Additional checks cover a 320-pixel layout at 200% text with a simulated keyboard inset, a dark project map with long names, Tab and Enter navigation, Ctrl+Enter submission, labeled tap targets, target size and home-screen contrast. File tests use temporary storage to verify checkpoint reload, monotonic updates, preservation of unknown data and byte-for-byte preservation of an existing project library.

## Repeat the native preview

On an x86_64 Linux desktop, launch the release bundle's `unai` executable. For a test with no personal project data, set `XDG_DATA_HOME` to an empty temporary directory for each launch and reuse that same directory throughout.

1. Check the two-column path at 1280 × 720 and the stacked view at 390 × 844. Choose **Start learning**. Confirm that planning comes before the worked example. Use Tab and Enter to move into the example.
2. Enter a rule that adds a fixed amount instead of multiplying. Check with Ctrl+Enter. Confirm a failing case and request a hint. Correct the rule and close the app after the pass message.
3. Reopen the app, choose **Resume rebuild** and confirm the editor is empty. Write the entire function. Confirm the next lesson unlocks and a separate review appears.
4. In review, try the earlier multiplier and check that the new problem catches the mismatch. Correct the rule. Relaunch and verify one mastered skill, the next lesson unlocked and an empty review queue. Check that the progress file has only a version, lesson ID and milestone.
5. Under **Projects**, open **Voxel workshop**. Inspect the map before showing source. Then open a temporary local folder with two small Dart files linked by a relative import. Reopen the app and follow the saved link. Confirm that it shows the import statement beside the correct target excerpt.

These checks used the actual Flutter Linux release in a virtual X display with software rendering. The extracted archive also launched with the system runtime libraries and imported and reopened the synthetic folder through the native GTK picker. Captures of the narrow layout use a resized Linux window. The release archive contains the Flutter bundle and a quick-start file only.

## Coverage limits

Android, iOS, Windows, physical touch input and screen-reader speech were not tested in this run. The Android signing workflow was not triggered. Public provider tests use controlled responses. Mastery means the learner rebuilt a function and passed a different task on the checker’s finite sample grid. It does not certify general Dart proficiency or a whole-project rebuild.
