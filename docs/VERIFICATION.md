# UNAI verification

## Read unfamiliar code · source checkpoint

This practice path was added after the 0.3.0-preview.3 APK. No new Android or desktop binary was built. The course and project storage formats are unchanged.

- `flutter analyze --no-pub` passed. All 15 case and link tests passed under the Dart VM. The temporary copies used `package:test/test.dart` in place of the Flutter test import, with the same assertions and project dependencies.
- A separate Dart check used temporary files to load the three maps, save a two-file synthetic ZIP, mark a project lesson complete and reload a mastered Dart lesson. The expected link survived reload and both saved files stayed byte-for-byte identical after reading.
- The shared host ran out of memory compiling the Flutter test listener. [Isolated run 51919169099](https://github.com/khonager/UNAI/actions/runs/51919169099/job/160522070116) then passed all 82 Flutter tests at `24f1522`, including the four reading-entry and five map tests. The binary preview predates these changes.

Run these tests on a host with Flutter 3.50.1 and sufficient free memory.

```sh
flutter test --no-pub -j 1 test/reading_cases_test.dart test/reading_links_test.dart
flutter test --no-pub -j 1 test/project_map_test.dart test/reading_entry_test.dart
```

For a manual check, open **Projects → Read unfamiliar code → Poster checkout**. Trace the checkout link, try an incorrect answer, return to the map and finish the three checks. Confirm that **Open source** appears only after success and that following the import shows the delivery charge. Reopen a local sample with a relative import, recall its target and check that the existing lesson progress is unchanged. Check a sample without links too. It should open the ordinary project map.

## Optional launcher repair

Run `flutter analyze --no-pub` and `flutter test --no-pub -j 1 -r expanded` on the source checkout, including `test/launcher_repair_test.dart`. The synthetic fixture has its own short-lived maps. No platform preferences, user projects or saved answers are involved.

1. Open **Projects → Read unfamiliar code → Launcher repair**. Pick the screen and a visual check. Confirm you can still open all three files.
2. Edit only one key. Check the failure, review a file and confirm the draft remains. Try display names in both fields to exercise the matching-name case.
3. Repair both keys, verify the result indicates a retry, then finish. Confirm the three original practice marks and Dart progress are unchanged. Reopen to try an independent repair with a fresh draft.

## Dart essentials 0.3 verification

The 0.3.0+3 course targets Flutter 3.50.1 and Dart 3.14.0. The 0.2 milestones and existing project library keep their original paths and IDs.

## Repeat the automated checks

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub -j 1 -r expanded
flutter build linux --no-pub --release
```

Flutter analysis reported no issues. All 62 tests passed together on the native Flutter test engine. The standard single-worker command stalled between suites under shared memory pressure. For this run, a temporary test entry point imported all seven unchanged test files and called each `main()`. The resident compiler stopped after producing the listener. Replaying that freshly compiled listener separately with the SDK’s `flutter_tester` and `test_core` returned exit code 0. The temporary harness stayed outside the tracked source.

The tests cover all 15 worked examples, independent handwritten answers and deliberately wrong attempts. The tablet journey begins at `UnaiApp`, completes all 15 guided tasks, rebuilds and independent problems, then opens the Voxel workshop map before its source.

- Phone checks cover retrying a bad answer and failed save, revealing hints in stages, returning to a blank editor and completing the final challenge. A synthetic Android keyboard test replaces a selection with a symbol and checks indentation, Tab traversal and submission.
- Layout and semantics checks cover a 320-pixel viewport at 200% text with a simulated keyboard, a dark project map with long names, labeled controls, touch sizes, contrast and hardware keyboard navigation.
- Checker tests cover scope, types, bounds, invalid list indices, a second loop, unreachable features, overflow, exact capacity and order-dependent shipping. Each list case is fixed and contains at most ten integers. [The course guide](../README.md#what-the-dart-checker-accepts) lists syntax and budgets.
- File tests exercise v1 migration, concurrent saves, unknown data, preservation of a separate project library, UTC due times, early success and a lapse. An injected clock covers all five intervals without changing the device clock.

## Native regression steps

Use a separate temporary `XDG_DATA_HOME` for these checks on Linux. Launch the Linux bundle’s `unai` executable and reuse the same temporary directory after closing the app. Do not edit an existing learner’s files.

1. Inspect the path at desktop and phone widths. Open a lesson and confirm the plan comes before code, then trace the worked example.
2. For upgrade coverage, use a copy of a version 1 progress file containing the original five mastered lessons. Confirm they remain mastered. Continue with **Price a recipe**. Submit a calculation that omits the fee and inspect the failing case. Correct it with Ctrl+Enter.
3. Close and relaunch. Choose **Resume rebuild** and confirm the editor is blank. Write the complete function. Verify the next lesson unlocks, the saved file has schema version 2 and no answer was stored.
4. In **Ship an order**, check that a stack that does not fit can be skipped while a later stack still fits. Rebuild and choose **Take final challenge**. The payout task starts empty. Verify orders of zero, exact fits and skipped orders. On success check that the next review date appears.
5. Open **Projects → Voxel workshop**. Confirm the map still precedes the source and a link opens the intended excerpt.

### Observed Linux results

The normal Linux release build was interrupted by shared memory pressure. For this native check, the installed Flutter debug engine ran the actual Linux GTK host, `lib/main.dart`, the Linux entries from the generated plugin registrant and the project's Flutter assets in an isolated virtual display. The app was compiled with the SDK's kernel compiler. All screenshots are native Linux windows, including the phone-width views.

A clean profile showed the first lesson. An isolated v1 fixture retained all five original mastered lessons. Omitting the recipe fee produced an expected 5 versus actual 0 mismatch. A corrected answer passed 289 cases. Restarting the process showed a blank rebuild. Passing the full function unlocked **Check supplies**. The resulting file held the previous five mastered IDs and one rebuilt ID, with no draft. The workshop map displayed the reading order before following an import into `crafting.dart`.

A separate fixture started with 14 mastered lessons and the last one ready to rebuild. A successful shipping rule opened an empty final challenge. A zero payout failed on a one-block order. The corrected function passed all 19 list samples. A process restart showed 15 mastered lessons and the new review scheduled one day ahead. The end-to-end tablet test also traversed the whole path from empty storage.

## Android preview verification

A private ARM64 preview was built with the Android launcher, resources and `lib/main.dart` from this branch. Its manifest has a separate ID, label and version. Android backup is disabled for the preview. The official UNAI Dev keystore was unavailable, and the existing release workflow is gated on a signing configuration. No tag or Core update was published.

The preview used the installed Flutter 3.50.1 Android release engine and `android_aot_bundle_release_android-arm64` target. The host used cached AndroidX libraries, AAPT2, Kotlin, ECJ, D8, zipalign and apksigner outside Gradle. A temporary build-only override selected the cached Java implementation of `path_provider_android` 2.2.22 for both registration and Dart. The checkout retains its original lockfile, plugin versions, Android application ID and signing checks.

| Check | Observed result |
| --- | --- |
| APK | `UNAI-0.3.0-preview.3-arm64.apk` |
| Manifest | `de.khonager.unai.preview`, version code 3, minimum API 24, target API 36, ARM64 only |
| Launcher | `de.khonager.unai.MainActivity`, application label **UNAI Preview** |
| Signature | APK v2 and v3 verified with a one-off preview key |
| SHA-256 of APK | `4999bc35dd38995148c151b36e581e375bbbc6fd8fba51bf0852e6d221634113` |
| SHA-256 of certificate | `cd2fc600c6acd6ff4cbb5c8aa88d7e560cb91bc02dd04412763b96b91bb00a7c` |

The package passed `apksigner verify --verbose --print-certs`, `zipalign -c -P 16 4`, archive CRC checks and a comparison against the compiled AOT payload and Flutter assets. DEX contains the activity, generated registrant and both native plugins. This verifies packaging only. No Android device or hardware-accelerated emulator was available to test launch, the system keyboard, file picking or storage at runtime.

For a device check, install **UNAI Preview** alongside the existing app. Leave UNAI Dev in place. In airplane mode, finish a guided task, force-stop the preview and check for **Resume rebuild**. Try the symbol row, review a completed lesson, import a synthetic ZIP and reopen it after relaunch. The preview uses a separate sandbox and cannot update or access UNAI Dev.

## Coverage limits

The Android preview is the distributable build for this milestone. No new Linux release archive is provided. Physical touch input, spoken screen-reader output, iOS and Windows were not exercised. Public repository tests use controlled responses. Finite examples check the authored rules and cannot certify general Dart proficiency.
