# UNAI

UNAI is a Flutter prototype for people who have shipped an app with AI and want to maintain it themselves. Bring a project you already care about and start learning from its actual files. The long-term goal is to rebuild a working project unaided. This first version teaches short excerpts and small calculations.

## Screenshots

0.3.0 offline course development preview; not the original stable build.

<img src="docs/screenshots/unai-030-dart-challenge.webp" alt="UNAI 0.3.0 preview: independent Dart coding challenge on a phone layout" width="360">

*UNAI 0.3.0 preview: independent Dart coding challenge on a phone layout.*

## Try it

Open **Voxel workshop** to learn offline. Its first lesson follows the rule that turns logs into planks. Predict the output, repair an off-by-one error, reproduce the rule with the source hidden, and add a new requirement. UNAI checks your expression against six examples. Equivalent expressions can pass.

To study your own project, choose **Open folder** on Linux or Windows, or **Import ZIP** on any supported platform. A ZIP of a private checkout works without provider sign-in. Local source is read on-device. The app saves selected excerpts and completed lessons in its application-support directory. Removing a saved course deletes that copy from the library.

To study public code, paste a project home URL from github.com, codeberg.org, or gitlab.com. GitLab subgroups are supported. The **Luanti** example uses the same public import as any other project. It needs a connection for the first import. Saved lessons, practice, and checks run offline. The prototype uses no model service, account, or paid API.

## What an import produces

Each import samples up to eight readable UTF-8 source files. UNAI favors common source directories and entry-point names. When sampled Dart, JavaScript, or TypeScript files import one another through a relative path, the course shows the exact import and lets you open its target. Each lesson records its path, line number, and source excerpt. Files containing a supported arithmetic return expression get prediction, repair, reconstruction, and extension tasks. Other recognized source files get a name-recall and a source-line exercise. These are reading exercises with text checks. Neither exercise type establishes mastery of the whole application.

The arithmetic runner interprets whole numbers, up to two named inputs, parentheses, addition, subtraction, and multiplication. It evaluates only the exercise expression. Repository programs never execute on import. Public imports use the hosts’ public APIs, read a bounded directory sample, and fetch files by blob ID. Local ZIPs support stored and deflated entries, up to 32 MiB per archive. Imports skip dependency and hidden directories and source files larger than 128 KiB. For a large project, use a folder or ZIP of the subsystem you want to study.

## Run from source

Use Flutter 3.50.1 with the native toolchain for your intended device. Run these commands from the project directory.

```sh
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d <device-id>
```

For a Linux desktop build, use `flutter build linux`. For Windows, use `flutter build windows` on Windows. For local Android development, use `flutter run` or `flutter build apk --debug`. The signed Core build is described below. Use `flutter build ios` for iOS. iOS builds require macOS and Xcode. Android development releases use the permanent package ID `de.khonager.unai.dev`.

## Install or update with Core on Android

In Core, open **UNAI**, choose the **Development** release, and install the universal APK. Enable automatic updates for the development channel if desired. Core checks on refresh and Android asks for installation confirmation.

The Android development signing alias is `unai-dev`. Keep the same keystore for every update. To build locally, set `UNAI_DEV_KEYSTORE` to the absolute path of the PKCS12 keystore and `UNAI_DEV_KEY_PASSWORD` to its password, then run `scripts/build-core-apk.sh`. The output is under `build/core/`.

`main` is the default branch. Use `unstable` for ongoing development and Core prereleases. Use `stable` to identify the tested baseline for stable releases.

For each development update, increase the build number in `pubspec.yaml` and push the source to `unstable`. For example, `0.1.0+2` uses tag `v0.1.0-dev.2`, Android version code 2, and version name `0.1.0-dev.2`. Keep earlier releases available so Core can compare versions.

- **Local signing.** Run `scripts/build-core-apk.sh` with the original keystore, then publish the verified APK as a prerelease on the matching source commit. For the example above, run `gh release create v0.1.0-dev.2 build/core/UNAI-0.1.0-dev.2-universal.apk --repo khonager/UNAI --target "$(git rev-parse HEAD)" --title "UNAI 0.1.0-dev.2" --generate-notes --prerelease --latest=false`.
- **GitHub Actions signing.** Configure repository secrets `UNAI_DEV_KEYSTORE_BASE64` and `UNAI_DEV_KEY_PASSWORD`, then enable the repository variable `UNAI_CI_SIGNING=true`. Push a matching annotated tag. The workflow tests, signs, verifies the original signing certificate, and publishes the APK to that development release.

## Project structure

- `lib/core/` contains the Dart importers, source selection, course model, exercise checks, and on-disk library.
- `lib/main.dart` handles file pickers, repository links, and the course library.
- `lib/study.dart` presents the lesson sequence using standard Flutter controls.
- `test/` covers local and public imports, offline persistence, and the practice flow.

A standalone app gives learners access on a phone and on their computer. The learning code lives outside the UI so a future editor integration can use the same course format. A possible paid offering is a maintained, authored course on a public project. Both personal and public imports are free in this prototype.
