# Vocal

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
![macOS 14+](https://img.shields.io/badge/macOS-14%2B-lightgrey)
![Android](https://img.shields.io/badge/Android-13%2B-green)

> Click, speak, click. Your words are typed where you were writing, and nothing you say leaves your device.

Vocal is free dictation for the Mac and Android. A little tape deck sits at the bottom of your screen. Click it, say what you mean, click it again, and the text is typed into whatever app you were in. The speech model runs on your own Mac or phone, so there's no account, no subscription and no cloud.

<p align="center">
  <a href="https://youtu.be/qUHLRhLPj3k"><img src="docs/media/vocal-film-poster.jpg" alt="Play the one-minute Vocal film" width="720"></a>
  <br>
  <sub>The one-minute film. Click to watch it on YouTube.</sub>
</p>

---

## Why I built this

Writing has always been hard for me. I know what I want to say. Getting it down is the hard part.

Talking is easy, so dictation should have been the answer. But the tools that help cost about $15 a month, and I wasn't going to pay that.

Open speech models are now good enough to run on a laptop. NVIDIA's Parakeet reads a four-and-a-half-minute recording in about 1.3 seconds on an M3 Max. So I built my own, and everything stays on my own machine.

I wanted it to feel like an object, not a settings page, so the recorder is a tiny tape deck. The reels turn while you speak, and a strip of label tape tells you what happened: how many words were typed, or what to do if something went wrong. Then I wanted the same thing on my phone, so there's an Android version too, a small reel that floats above the keyboard.

---

## Install

| | Download | Needs |
| --- | --- | --- |
| **Mac** | [**Vocal.dmg**](https://github.com/Hook12aaa/vocal/releases/latest/download/Vocal.dmg) | Apple Silicon, macOS 14 (Sonoma) or later |
| **Android** | [**Vocal.apk**](https://github.com/Hook12aaa/vocal/releases/latest/download/Vocal.apk) | Android 13 or later |

Both download the speech model the first time you open them, so do that on Wi-Fi.

### Mac

1. Open `Vocal.dmg` and drag **Vocal** into **Applications**.
2. Open Vocal. Your Mac will say it can't verify it. Click **Done**.
3. Go to **System Settings → Privacy & Security**, scroll down, and click **Open Anyway** next to Vocal. You only do this once.
4. A window called **Let's set up Vocal** asks for two things: **Allow microphone** and **Allow typing**. That's it.

Why the warning? Apple charges $99 a year to have apps checked, and I haven't paid it. If you'd rather not take my word for it, the code is all here and you can [build it yourself](#build-it-yourself).

To have Vocal open when you log in, add it in **System Settings → General → Login Items**.

### Android

1. Open `Vocal.apk` on your phone. If Android asks, allow your browser to install apps.
2. Open **Vocal** and follow setup. It asks for the microphone, then takes you to **Accessibility** to turn Vocal on, then asks to stay awake in the background.
3. If Android says the setting is restricted, go to **Settings → Apps → Vocal**, tap **⋮**, then **Allow restricted settings**. Android does this to any app that needs Accessibility and didn't come from the Play Store. Setup shows you where it is.

The model is about 670 MB. It waits for Wi-Fi unless you tell it mobile data is fine.

Now tap into any text field. The reel eases in above the keyboard. Tap it, speak, tap again.

---

## Using it

**On the Mac.** Click the deck or press **⌥ Space** to record. It keeps recording until you click again; it never cuts you off. When you stop, the speech is turned into text on your Mac and typed into the app you were in. If you've moved to another app by then, the text goes on the clipboard instead, and the deck tells you to press ⌘V.

You can start a new recording while the last one is still being read. Each one lands in order, in the app you were in when you stopped it.

The cassette in the menu bar opens Settings: your microphone, the shortcut, your last three dictations with **Insert** and **Copy**, and **All history**.

<p align="center">
  <img src="docs/images/pill.png" alt="The Vocal tape deck recording, its reels turning and the voice print running onto the take-up reel" width="348">
</p>

**On Android.** The reel appears whenever the keyboard is open and hides when it goes away. Tap it to record and tap again to stop. Your words are typed straight into the field, without touching your clipboard. Long-press the reel to see your recent dictations. You can drag it to either edge of the screen.

Every message the deck or the reel can show, and what tapping it does, is in [docs/design.md](docs/design.md).

---

## Privacy

The whole point is that your voice stays with you.

- **Nothing leaves your device.** Transcription runs on your Mac or phone. The only network traffic is the one-time download of the speech model from Hugging Face.
- **History stays local, and you choose how long.** Vocal keeps the text of each dictation, when you said it and which app it was for. The default is 24 hours, and you can pick 1 hour, 7 days or Off. On the Mac it lives in `~/Library/Application Support/Vocal/History/`, which is excluded from backups. On Android it's in the app's private storage and isn't included in phone backups.
- **Off really means off.** Turning history off deletes the files straight away and nothing more is written to disk. On the Mac, the one most recent dictation that was copied rather than typed is still held in memory, so you can still insert it. It's gone when your next dictation lands, when you delete it, or when Vocal quits.
- **Passwords aren't kept.** On the Mac, nothing goes into history if macOS has secure input on, as it does in a password field. On Android the reel doesn't appear in password fields at all.
- **Audio is temporary.** Each recording is written to disk while you speak, so a crash can't lose it, and deleted once its text has landed. If the text doesn't land, only the most recent of those recordings is kept, so you can try it again.
- **Your clipboard is left as you had it.** On the Mac, Vocal types by pasting, then puts back what you'd copied. It only does that when macOS lets it read the clipboard without asking and nothing else has changed the clipboard since. It never reads or restores anything marked as a password or as temporary. On macOS 15.4 and later, reading the clipboard can need your permission, and Settings will ask. Until you allow it, your dictation stays on the clipboard. On Android, dictation never goes through the clipboard; only **Copy** puts anything there.

---

## How it works

The Mac app is a Swift app, SwiftUI and AppKit, on top of a local Swift package, `VocalKit`, with one module for each job. The speech model is NVIDIA's Parakeet TDT 0.6B v2, run on the Neural Engine through [FluidAudio](https://github.com/FluidInference/FluidAudio). Text is typed into other apps by pasting, with Accessibility permission.

The Android app runs the same model, int8, through [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx) on the phone's CPU. An accessibility service shows the reel above the keyboard and types the text straight into the focused field.

The deck, the app icon and the Android reel are rendered in Blender from scripts in `tools/`.

[docs/design.md](docs/design.md) explains why it behaves the way it does.

```
App/                  The Mac app: lifecycle, the deck window, setup, settings, history, menu bar
Packages/VocalKit/
  VocalCore           The dictation state machine, the take queue, landing text, history
  VocalAudio          Recording, input devices, the signal that drives the reels
  VocalEngines        Parakeet: download, warm-up, transcription
  VocalSystem         Permissions, focus tracking, the clipboard, typing into other apps
  VocalAppCore        App decisions kept testable without the UI
  TapeUI              The deck, Settings, History and setup screens
android/              The Android app: :core (logic), :ui (screens), :app (service and wiring)
tools/                Blender scripts for the deck, the icon and the reel
scripts/              The no-comments check and build helpers
docs/                 Design notes, specs, and the pictures in this README
```

---

## Build it yourself

### Build the Mac app

You need a Mac with Apple Silicon running macOS 14 (Sonoma) or later, Xcode, and [Homebrew](https://brew.sh).

**1. Get the code and the one build tool it needs.**

```sh
brew install xcodegen
git clone https://github.com/Hook12aaa/vocal.git
cd vocal
```

**2. Make a signing certificate (once).**

Vocal types for you, which needs Accessibility permission. macOS ties that permission to the app's signature, so every build has to be signed the same way or you'd be asked again after every rebuild. A free self-signed certificate does the job:

1. Open **Keychain Access**, then from the menu choose **Keychain Access → Certificate Assistant → Create a Certificate**.
2. Name it `Vocal Local Signing`.
3. Set **Identity Type** to **Self Signed Root** and **Certificate Type** to **Code Signing**.
4. Click **Create**.

<details>
<summary>Got an Apple developer account? Use that instead.</summary>

Run `make Signing.xcconfig` to create the file, then edit it:

```
CODE_SIGN_STYLE = Automatic
CODE_SIGN_IDENTITY = Apple Development
DEVELOPMENT_TEAM = <your 10-character Team ID>
```

Your Team ID is in Xcode, under **Settings → Accounts**. `security find-identity -v -p codesigning` lists the identities your Mac can sign with.

</details>

**3. Build and install.**

```sh
make install
```

This builds Vocal, copies it to `/Applications`, adds it to your login items and opens it.

To update later, `git pull` and run `make install` again. Your permissions stay, because the signature is the same.

<details>
<summary>Other make targets</summary>

| Command | What it does |
| --- | --- |
| `make run` | Builds into `build/DerivedData`, quits any running Vocal and opens the new build, without installing it. |
| `make app` | Generates the Xcode project and builds, without opening anything. |
| `make clean` | Removes the build output, the generated Xcode project, and the generated `App/Info.plist` and `App/Vocal.entitlements`. |

[CONTRIBUTING.md](CONTRIBUTING.md) has the rest.

</details>

### Build the Android app

I built and tested the Android version on a Samsung Galaxy foldable. You need [Android Studio](https://developer.android.com/studio) installed on your Mac (the build uses its Java and Android SDK) and a phone running Android 13 or later.

1. On the phone, turn on **Developer options → USB debugging** and plug it into your Mac.
2. In your clone of this repository, run:

   ```sh
   make android-install
   ```

Then open Vocal and follow setup, as above. If you already have the downloaded version, uninstall it first: the two are signed differently, so Android won't swap one for the other.

---

## Credits

- [Parakeet TDT 0.6B v2](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v2) by NVIDIA, CC-BY-4.0. The Mac uses the CoreML conversion `FluidInference/parakeet-tdt-0.6b-v2-coreml`, and Android uses the int8 ONNX export from sherpa-onnx. Check the model pages before you redistribute the model.
- [FluidAudio](https://github.com/FluidInference/FluidAudio), Apache-2.0.
- [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx), Apache-2.0.

## Licence

MIT. See [LICENSE](LICENSE). Use it, fork it, and talk instead of type.
