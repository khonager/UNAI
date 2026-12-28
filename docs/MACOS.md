# UNAI for Mac

The Development ZIP contains `UNAI.app` for Intel and Apple silicon on macOS 13 or newer. The application identifier is `de.khonager.unai.macos.dev`. The executable is `Contents/MacOS/UNAI`. This build uses the local ad hoc signature provided by Xcode. It has no Developer ID signature or Apple notarization. A downloaded copy may be blocked by macOS. Leave Gatekeeper enabled.

## From source

Use Flutter 3.50.1 and Xcode on a Mac. In the repository root run the following commands.

```sh
flutter pub get --enforce-lockfile
flutter run -d macos
FLUTTER_MACOS_ARM64_ONLY=false flutter build macos --release --target=tool/macos_entry.dart
```

The distribution entry calls the shared `lib/main.dart`. In a verification launch it reports one fixed message after Flutter rasterizes the first frame. It never logs lesson content. The release sandbox allows read-only access to user-selected ZIPs and folders. Outbound network access supports the optional public repository importer. Lessons, reading practice, saved progress and local imports work offline. Progress and imported excerpts remain in application support inside the user’s sandbox.

## Verification and releases

The macOS Development workflow runs on relevant changes to `unstable`. Increase the build number in `pubspec.yaml` for each Core update. The ZIP name includes the version and build. Each prerelease tag also includes its workflow run ID and attempt. The workflow never edits the Core catalog.

- Analyze and run the Flutter tests against the lockfile.
- Build a release and archive only the app, preserving internal framework links. Unpack and check the bundle identity, entitlements, Intel and Apple silicon slices and signature.
- Open the extracted app through Launch Services, confirm its native window stays visible and check first-frame rendering on a second launch.
- In a temporary source copy, add the SDK integration test dependency and give the test app its own sandbox identity. Launch the same debug test binary twice with the normal app entry on the native Mac. Use Flutter’s simulated keyboard to submit an incorrect answer, correct it, check the saved checkpoint, then start a new process and resume the blank rebuild. The app’s ordinary file store and path provider run on the Mac. Use only a fresh CI account. The test refuses to replace existing lesson progress.
- A separate job verifies the ZIP digest, publishes a GitHub Development prerelease and checks the asset metadata and tag commit.

The native window, rendering and lesson checks run on an Intel Mac. CI verifies both slices but does not exercise Apple silicon hardware. Download quarantine, installation through Core and physical hardware interactions require separate verification.
