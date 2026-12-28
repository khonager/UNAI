# UNAI

UNAI is a Flutter app for people who have shipped an app with AI and want to maintain it themselves. Learn to write small Dart functions from memory, then study the files of a project you care about. No account or model service is required.

## Learn offline

Choose **Learn → Start learning**. The 15 **Dart essentials** lessons take you from a one-line calculation to packing orders for a voxel workshop.

| Unit | Lessons | What you will build |
| --- | --- | --- |
| Functions and expressions | Cut planks, Update stock, Mix clay, Earn a bonus, Pack a crate | Name inputs, group operations and apply a threshold |
| Variables and decisions | Price a recipe, Check supplies, Track a balance, Set a toll | Give intermediate results types and use decisions to change a total |
| Lists and loops | Count slots, Inspect the queue, Total a haul | Handle an empty list, read an item safely and accumulate a total |
| Inventory challenges | Filter stacks, Find the largest stack, Ship an order | Filter items, track a maximum and pack whole stacks in order |

1. Plan the rule in words. Identify the inputs and the result before seeing code.
2. Trace a worked example with a different rule.
3. Write the missing expression or function body. Two optional hints guide your reasoning. Select **Check answer** or press Ctrl+Enter or Cmd+Enter. Enter continues the current indentation, Tab moves focus and Escape leaves the editor. Swipe the symbol row on a phone to insert punctuation or replace a selection.
4. Rebuild the entire function from memory. The editor starts blank and hides the example and hints. Passing unlocks the next lesson and adds a different problem to the review queue.
5. Solve the new problem independently to earn mastery. The final challenge combines list traversal, decisions and two running totals to work out a dispatch payout.

Review intervals grow from 1 to 3, 7, 14 and 30 days, then stay at 30 days. The next review alternates between recalling the original rule and applying it to the other task as you move up the intervals. Early success keeps the same date. A wrong, nonempty review answer makes the skill due immediately. It keeps your mastery and restarts the interval at one day on success. The date is stored in UTC and displayed in local time. There are no notifications or daily gates.

## What the Dart checker accepts

Guided practice takes an expression or the statements inside a function body. Rebuild and review take one `int` function with the specified name and parameters in order. It takes one or two `int` inputs or one read-only `List<int>`. Use an arrow expression or a block with one final return statement. Individual lessons require you to use the skill on at least one sampled path. An unused local earns no credit.

- Use decimal integers, parentheses, unary minus, `+`, `-`, `*`, integer comparisons (`<`, `<=`, `>`, `>=`, `==`, `!=`) and `? :`.
- Declare initialized `int` and `bool` locals with optional `final`. Change a mutable integer with `=`, `+=` or `-=`. Use braces around each `if` and `else` block.
- Read a list with `.length` or an index. Use at most one `for (int item in items)` loop over the input list. Calls, recursion, additional loops, imports, comments, list writes, `&&` and `||` are outside this subset.

UNAI parses the answer and checks the supported operations offline. It never compiles or runs submitted Dart. Limits are 512 UTF-16 code units, 128 tokens, 64 nesting levels, five digits per literal, 512 evaluation steps per sample and an absolute value of 1,000,000 per arithmetic result. The checker tries integer inputs from 0 through 10, then 12, 15, 20, 25, 30 and 100. For pairs it checks all 289 combinations. The [19 list samples](lib/core/dart_check.dart) range from empty to ten items. Feedback shows a syntax tip or the first failing case. Passing a finite set of examples leaves other inputs untested.

## Local progress

UNAI reads 0.2 checkpoints from `dart-progress-v1.json` in application support. On the first change, the same file upgrades to version 2 with lesson IDs, milestones and review schedules. A previously mastered skill stays mastered and is ready for review. A rebuild in progress still opens at the blank editor. Draft answers disappear when you leave. Your project library and its progress remain separate in `unai-library-v1.json`. Keep a copy before downgrading because 0.2 cannot read version 2.

## Read unfamiliar code

Choose **Projects → Read unfamiliar code** in the latest source checkout. Each practice project starts with a map of three Dart files. Follow the arrows from the entry point to see which file owns each decision. Check your prediction and your proposed change before you open the source.

- **Poster checkout** traces a delivery charge and adds a pickup option.
- **Stock alert** follows a total through two helpers to explain a missed warning.
- **Bike rental** tests how a change to the billing interval affects short rides.

The three checks in each example have fixed answers and explanations. You can return to the map after a miss. After the last check, choose **Open source** to compare the files. The checkmarks last until you leave this practice area. Practice leaves Dart mastery and project completions unchanged.

**Launcher repair** is a separate optional exercise. In a fictional launcher, changing Sketchpad also changes Puzzlebox. Pick a file to investigate, predict how to check the saved settings, then inspect any of the three files even if your guess was wrong. Edit the read and write keys and select **Test repair**. A hint is available. Results distinguish independent work, review, retries and hints for this visit. Drafts disappear on exit.

Each field takes one expression of at most 48 UTF-16 code units. The checker recognizes the variables `projectId` and `displayName`, the quoted literal `'channel'`, and a single quoted interpolation of either variable with an optional `channel:` prefix. Single or double quotes and braced variables are supported. These choices map to fixed operations on two temporary maps. Checks cover defaults, reopened preferences, independent updates and two projects named Studio. No learner code runs or touches device preferences.

Under **Try your own project**, pick a local ZIP, open a desktop folder or revisit a saved local sample. Practice asks you to recall the destination of up to three saved import or export lines. UNAI skips ambiguous links and opens the usual project map if none qualify. A file reference alone cannot establish what runs or whether a project has a bug. UNAI keeps the imported excerpts in the existing local library. This path never uploads or executes the files.

## Study a project

Open **Projects → Voxel workshop** to follow the same ideas into source files offline. The project map suggests a reading order before opening an excerpt. Follow a link to see its exact import or export and the target file. The first calculation turns logs into planks. Predict the output, repair an off-by-one error, reproduce the rule with the source hidden, and add a new requirement. This older expression exercise checks six examples.

To study your own project, choose **Open folder** on Linux, Windows or macOS, or **Import ZIP** on any supported platform. A ZIP of a private checkout works without provider sign-in. Local source is read on-device. The app saves selected excerpts and completed lessons in its application-support directory. Removing a saved course deletes that copy from the library.

To study public code, paste a project home URL from github.com, codeberg.org, or gitlab.com. GitLab subgroups are supported. The **Luanti** example uses the same public import as any other project. It needs a connection for the first import. Saved lessons, practice, and checks run offline. The prototype uses no model service, account, or paid API.

## What an import produces

Each import samples up to eight readable UTF-8 source files. UNAI favors common source directories and entry-point names. The map shows up to three unambiguous relative imports or exports among sampled Dart, JavaScript and TypeScript files. It only describes the sample. Each lesson records its path, line number, and source excerpt. Files containing a supported arithmetic return expression get prediction, repair, reconstruction, and extension tasks. Other recognized source files get a name-recall and a source-line exercise. These are reading exercises with text checks. Neither exercise type establishes mastery of the whole application.

The project arithmetic runner interprets whole numbers, up to two named inputs, parentheses, addition, subtraction, and multiplication. It evaluates only the exercise expression. Repository programs never execute on import. Public imports use the hosts’ public APIs, read a bounded directory sample, and fetch files by blob ID. Local ZIPs support stored and deflated entries, up to 32 MiB per archive. Imports skip dependency and hidden directories and source files larger than 128 KiB. For a large project, use a folder or ZIP of the subsystem you want to study.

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

## macOS Development

Use an Intel or Apple silicon Mac with macOS 13 or newer. Run `flutter run -d macos` from source or see the [Mac packaging and verification guide](docs/MACOS.md). The Development ZIP uses an ad hoc signature without Apple notarization. Keep Gatekeeper enabled.

## Linux desktop

Build the desktop app with `flutter build linux --release`. Run `./build/linux/x64/release/bundle/unai` and keep its `lib/` and `data/` directories alongside it. Use `flutter run -d linux` to try the debug build. The 0.3 native checks used the debug engine. See [verification](docs/VERIFICATION.md) for the test scope.

## Android private preview

The separate **UNAI Preview 0.3.0-preview.3** build targets ARM64 devices running Android 7.0 or later. It predates the reading practice path. Its package `de.khonager.unai.preview` and signing certificate are unique to this one-off preview. Its signing key was discarded after verification. It installs alongside UNAI Dev with empty storage. It cannot update the development build or read its projects. Keep the existing app installed to retain its data. This preview is outside the Core update channel. See [verification](docs/VERIFICATION.md) for build differences and test coverage.

## Install or update with Core on Android

In Core, open **UNAI**, choose the **Development** release, and install the universal APK. Enable automatic updates for the development channel if desired. Core checks on refresh and Android asks for installation confirmation.

The Android development signing alias is `unai-dev`. Keep the same keystore for every update. To build locally, set `UNAI_DEV_KEYSTORE` to the absolute path of the PKCS12 keystore and `UNAI_DEV_KEY_PASSWORD` to its password, then run `scripts/build-core-apk.sh`. The output is under `build/core/`.

`main` is the default branch. Use `unstable` for ongoing development and Core prereleases. Use `stable` to identify the tested baseline for stable releases.

For each development update, increase the build number in `pubspec.yaml` and push the source to `unstable`. For example, `0.1.0+2` uses tag `v0.1.0-dev.2`, Android version code 2, and version name `0.1.0-dev.2`. Keep earlier releases available so Core can compare versions.

- **Local signing.** Run `scripts/build-core-apk.sh` with the original keystore, then publish the verified APK as a prerelease on the matching source commit. For the example above, run `gh release create v0.1.0-dev.2 build/core/UNAI-0.1.0-dev.2-universal.apk --repo khonager/UNAI --target "$(git rev-parse HEAD)" --title "UNAI 0.1.0-dev.2" --generate-notes --prerelease --latest=false`.
- **GitHub Actions signing.** Configure repository secrets `UNAI_DEV_KEYSTORE_BASE64` and `UNAI_DEV_KEY_PASSWORD`, then enable the repository variable `UNAI_CI_SIGNING=true`. Push a matching annotated tag. The workflow tests, signs, verifies the original signing certificate, and publishes the APK to that development release.

## Project structure

- `lib/core/` contains the Dart importers, source selection, course model, exercise checks, and on-disk library.
- `lib/main.dart` opens Learn and Projects, handles pickers and repository links, and shows the course library.
- `lib/dart_path.dart`, `lib/dart_editor.dart` and `lib/dart_practice.dart` present the authored lessons, checkpoint status and review queue.
- `lib/study.dart` presents the lesson sequence using standard Flutter controls.
- `test/` covers local and public imports, offline persistence, and the practice flow.

A standalone app gives learners access on a phone and on their computer. The learning code lives outside the UI so a future editor integration can use the same course format. A possible paid offering is a maintained, authored course on a public project. Both personal and public imports are free in this prototype.
