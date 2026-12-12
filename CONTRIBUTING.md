# Contributing

## Layout

The README's [How it works](README.md#how-it-works) says what each module and folder is responsible for. Two things it leaves out:

- `project.yml` is the XcodeGen spec. `Vocal.xcodeproj` is generated, so edit `project.yml`, not the project. XcodeGen also writes `App/Info.plist` and `App/Vocal.entitlements` from `project.yml`, so neither is tracked. The one tracked file inside `Vocal.xcodeproj` is the app's `Package.resolved`, which pins the app's whole package graph; the package's own `Packages/VocalKit/Package.resolved` pins the package's.
- `vocal-rec-check` in `Packages/VocalKit` is a command-line check of the real recorder (see below).

Read `docs/design.md` before changing behaviour.

## Make targets

| Target | What it does |
| --- | --- |
| `make test` | Runs the package tests (`swift test` in `Packages/VocalKit`). |
| `make app` | Generates the project and builds a Release `Vocal.app` into `build/DerivedData`. Copies `Signing.example.xcconfig` to `Signing.xcconfig` if it is missing. |
| `make run` | Builds, quits any running Vocal and opens the new build. |
| `make install` | Builds, quits any running Vocal, copies it to `/Applications`, adds it to login items and opens it. |
| `make quit` | Quits a running Vocal and waits up to 10 s for it to go. |
| `make clean` | Removes the build output, the generated project and the generated `App/Info.plist` and `App/Vocal.entitlements`. |
| `make check` | Fails if any tracked source contains a comment (`scripts/check-no-comments`). Markdown, JSON, plist and `.gitignore` are not scanned, by design. |
| `make check-tests` | Runs the comment checker's own tests (`scripts/comment_scan`). |
| `make check-render-tests` | Runs the render tools' own tests (`tools/icon-render`). Needs NumPy and Pillow; not run in CI. |

`make app` and `make run` run `xcodegen` and `xcodebuild` in a clean environment, so a conda or Homebrew toolchain's `CC`, `LD` or `codesign` cannot break the build. Pass extra `xcodebuild` settings with `XCODEBUILD_FLAGS`, for example `make app XCODEBUILD_FLAGS=CODE_SIGNING_ALLOWED=NO`, which is how CI builds without a signing identity.

## Android

`android/` is a Gradle project with three modules: `:core` (pure Kotlin: the dictation state machine, take queue, piece cutting and download policy), `:ui` (the bubble and the setup and settings screens, with Paparazzi snapshots) and `:app` (the accessibility service, recorder, model and wiring). The `android-` targets use Android Studio's bundled JDK (`/Applications/Android Studio.app/Contents/jbr/Contents/Home`, overridable with `ANDROID_JAVA_HOME`) and the SDK in `ANDROID_HOME`, or `~/Library/Android/sdk` if that is unset.

| Target | What it does |
| --- | --- |
| `make android-deps` | Writes `android/local.properties` with the SDK path and fetches the pinned sherpa-onnx library into `android/app/libs`. |
| `make android-test` | Runs the `:core` tests, verifies the `:ui` Paparazzi snapshots and runs the `:app` unit tests. |
| `make android-app` | Builds the debug APK, `android/app/build/outputs/apk/debug/app-debug.apk`. |
| `make android-install` | Builds the APK and installs it with `adb` on a phone connected over USB with USB debugging on. |

## Releases

`make release` puts `Vocal.dmg` and `Vocal.apk` in `build/release`. Commit first: the Mac app is built from a clean clone of the current commit in `/private/tmp`, so the download carries no path from your machine.

- The version is `MARKETING_VERSION` in `project.yml` and `versionName` in `android/app/build.gradle.kts`. Raise `versionCode` too, or Android refuses the update.
- The APK is signed with the key described in `~/.vocal-release/key.properties` (`storeFile`, `storePassword`, `keyAlias`), or the file named by `ANDROID_RELEASE_KEY`. Every release needs the same key, or Android refuses the update.
- The Mac app is signed with the identity in `Signing.xcconfig`. Keep it the same between releases, or people have to allow typing again. It is not notarised.

## Before you open a pull request

```sh
make check
make check-tests
make test
make app
make android-test
```

CI (`.github/workflows/ci.yml`) runs all five, in four jobs.

## Tests

Each library in `VocalKit` has its own test target, and a test lives in the target of the module that owns the logic it pins. The tests use Swift Testing, and the helpers and fixtures shared by the test targets that need them live in `TestFixtures`. The suite covers the motif maths, the state machine, the insertion path (with the pasteboard and event poster faked), the dictation history and its retention, pill placement, and snapshot renders of every TapeUI state. Snapshots are rendered in sRGB with the aqua appearance, so they do not change with the display or with dark mode, and live in `Packages/VocalKit/Tests/TapeUITests/__Snapshots__`.

The model integration tests download the real model and transcribe a fixture. They are skipped unless you opt in:

```sh
cd Packages/VocalKit
VOCAL_MODEL_TESTS=1 VOCAL_MODELS_ROOT=/path/to/a/models/folder swift test --filter TranscriberIntegrationTests
```

`VOCAL_MODELS_ROOT` must name the folder the tests download the model into. Expect about 500 MB of downloads the first time.

To see every state of the deck, the settings panel and the setup window on one sheet, render the contact sheet:

```sh
cd Packages/VocalKit
VOCAL_SHEET=/tmp/sheet.png swift test --filter ContactSheet
```

Set `VOCAL_SHEET_SCALE=1` for a 1× sheet.

## Checking the microphone

`swift run vocal-rec-check` (in `Packages/VocalKit`) records 3 s from the system default mic through the real `MicRecorder`, then prints start latency, time to first signal frame, and the resulting file's duration and format.

## Regenerating the art

- The deck's layers: [tools/deck-render](tools/deck-render/README.md).
- The app icon and `docs/images/header.png`: [tools/icon-render](tools/icon-render/README.md).

- `docs/media/vocal-film-poster.jpg`: a still from the film, which is on [YouTube](https://youtu.be/qUHLRhLPj3k) and was made outside this repository.

The deck and the icon need Blender 4.1. After regenerating the deck, re-record the TapeUI snapshots and look at every image diff before committing.

## Conventions

- **No comments.** Names, types and small functions say what the code means. The reasons live in `docs/design.md`. `make check` fails on any comment.
- **One main type per file**, named after it. No god types: each type has one job, and each function works at one level of abstraction.
- **Errors surface.** No swallowed errors, no fallback defaults, no placeholder data on a user path. A failure reaches the person or the log.
- **Tests at the right level**, in the module that owns the logic.
- **Refactors don't change behaviour.** Every existing test and snapshot stays green.
- **Nothing pops.** Anything that appears or disappears animates.
- **Commits** read `type: sentence`, with a type such as `feat`, `fix`, `refactor`, `test`, `docs` or `build`, and say what the code now does.
- Keep every target warning-free under Swift 6 strict concurrency.
- UI changes need snapshot tests for every state. Do not re-record a snapshot to make a test pass. When a change is meant to alter a picture, re-record it and look at every image diff before committing.
- Motion must be driven by the real microphone signal or real transcriber progress, never decoration.
- User-visible text is plain English, with no tape jargon. The pill's messages live in `TapeUI/Pill/PillCopy.swift`.
