# Vocal: design notes

## What it is

Vocal is a dictation app for the Mac. You click, you speak, you click again, and your words are typed into whatever you were writing in. The speech model runs on the Mac itself, so nothing you say leaves it.

It was built for someone who dictates for accessibility reasons, every day, and so it has to be dependable and take no effort. It is published for anyone who dictates the same way. The bar for every screen is that a non-technical person can use it without being shown how: the engineering stays underneath, and the surface is plain.

## The interaction

A small tape deck sits at the bottom centre of the screen, 12 pt above the Dock. Click it and it records; click it again and it stops. It never stops on its own. ⌥ Space starts and stops recording the same way, and can be changed in Settings. It differs from a click in two places: while the setup window is open, or before the deck has first appeared, it brings setup forward; and when the deck shows a "tap to …" message, a click fixes the problem while ⌥ Space starts a recording.

When you stop, the take is transcribed and typed into the app that had focus at the moment you stopped. Unless history is off or secure input was on at the stop, the text is also kept in the dictation history, so it can be inserted again from Settings if it went to the wrong place. If focus moved while the take was being read, Vocal types nothing, says the text is copied, and never pulls the old app back to the front.

You can click again while a take is still being read. A new recording starts at once, and the takes land strictly in the order they were recorded, each into its own target.

The deck can be dragged anywhere and remembers its spot and display. It grows upwards, so messages appear above the deck and never cover what is under it.

## The deck

The deck is a voice-operated tape machine, and every moving part is driven by the real microphone signal or the real state of the take. Nothing moves for decoration, and nothing counts while you talk.

- **Tape and reels.** Tape runs at `level × 42 pt/s`, so the reels turn while you speak and stop when you pause. The take-up pack grows and the supply pack shrinks by conserving area, and each reel spins at the speed its radius implies. Hubs carry a motion blur proportional to their spin.
- **Voice print.** The tape between the head and the take-up reel carries a printed waveform of your voice: four tracks drawn from 24 log-spaced frequency bands, written at the head and carried away by the tape. Pauses leave blank tape.
- **Lamp.** The REC lamp's glow is your level.
- **Head.** Its tint is the state: dark at rest, red while recording, blue while reading, magenta when something needs fixing. Between the click and the microphone actually running, the deck shows a dim lamp and still reels; the red light means the mic is live and the first word will be kept.
- **Long takes.** When the supply reel runs out, the deck auto-reverses to side B. The picture never caps or interrupts a recording.
- **Stop.** The tape is cut, the take drops out as a strip, and the blue read head sweeps it while the model works. The model reports no progress, so the sweep is an honest indeterminate pass, not an invented percentage.
- **Queue mark.** A small mark shows how many earlier takes are still being read.

The only number you ever see is the word count, after you stop. Under Reduce Motion the reels hold still and nothing blurs, but the print still appears.

## What the pill says

Messages are written on label tape, in plain English. When one ends in "tap to …", tapping the pill fixes it. Labels fade after 2.4 s.

| The pill says | When | Tapping it |
| --- | --- | --- |
| `24 words typed` | The text was typed in. | Starts a recording |
| `Copied — press ⌘V to paste` | Focus moved, or Vocal was in front. | Starts a recording |
| `Didn't catch anything` | No words were recognised. | Starts a recording |
| `Switched to MacBook mic` | The chosen mic went away mid-take; recording carried on. | Stops, as usual |
| `Couldn't hear that — tap to try again` | Transcription failed after one automatic retry. | Retries the kept take |
| `Vocal can't hear you — tap to fix` | Microphone access is off. | Asks for it, or opens the Microphone privacy page |
| `Copied — tap to let Vocal type` | Typing access is off; the text is on the clipboard. | Asks for it and opens the Accessibility privacy page |
| `Getting ready… NN%` / `Setting up — tap to finish` | The speech model is downloading or missing. | Opens setup |
| `No microphone — tap to choose one` | No usable microphone. | Opens Settings |
| `Mic unplugged — tap to try again` | The mic went away and there was no other. | Transcribes what was kept |
| `Couldn't save — tap for help` | The take couldn't be written. | Shows the Takes folder |

## Decisions

**Local only, one model.** Transcription is on-device or it doesn't ship; the only network traffic is the one-time model download. The model is NVIDIA's Parakeet TDT 0.6B v2, the English-only variant, run on the Neural Engine through FluidAudio. It reads a four-and-a-half-minute take in about 1.3 s on an M3 Max. There is no model choice anywhere in the UI: the surface has to work for someone who couldn't judge between models. A Python/MLX engine alongside the app and whisper.cpp were both rejected: the first for the fragility of two processes, the second because it rules out Parakeet.

**Placement.** The deck's default spot is the bottom centre of the screen's visible frame, rather than the screen's edge, so the Dock can never cover it. Every layout keeps the deck's bottom edge at the same height, so the deck stays still while labels grow above it. The window grows at once but shrinks 0.4 s later, so the closing spring is never clipped. If the Dock or display changes so a dragged pill would not fit, it is nudged just far enough to stay on screen and returns when it fits again.

**Nothing said is lost.** Each take streams to a file as it is recorded, so a crash, quit or sleep cannot lose it; the file is deleted once its text has landed. Recording starts only once the input is running, and the light turns red only then. A failed write keeps what was written before it. Transcription retries once on its own, and only the most recent failed take is kept, for retry. The audio is a safety net for the take in hand; the text history is separate, and is covered under Privacy below.

**Microphones.** The chosen microphone is remembered by its device ID, which survives reconnects and restarts, where its name does not. It is used only while it is present and is never silently swapped. The single exception is losing the mic mid-take: recording carries on with the built-in mic into the same file, and the pill says so. The audio engine's own private aggregate device is never offered as an input, since no other app can see it.

**Takes land in order.** Takes form a first-in, first-out queue, and each keeps the target captured at its own stop. Copying and pasting are serialised, and after posting ⌘V the next take waits 300 ms before touching the clipboard: back-to-back takes could otherwise replace the pasteboard before the target app had read the first one, losing its words while the label said "typed". The ⌘V comes from a private event source with its flags set outright, so an ⌥ still held from ⌥ Space cannot turn it into ⌥⌘V. Vocal itself is never a paste target, because its own panels can be frontmost and text meant for another app must not land in them. The text goes onto the clipboard as an item marked transient. After the paste, Vocal puts back what was there before, but only when it can read the clipboard without macOS asking, nothing else has changed the clipboard in the meantime, and the earlier contents were not marked concealed or transient. When Vocal copies instead of typing, the text stays on the clipboard; leaving it there is the point.

**Permissions and signing.** macOS ties the Accessibility grant to the app's code signature, so every build must be signed with one stable identity or the grant resets on each rebuild. The debug dylib split is turned off because it fails library validation under the hardened runtime when the identity has no Team ID. Typing-access requests spaced less than 3 s apart count as one, so a double-clicked button never stacks two system prompts. If typing access still isn't seen 5 s after returning from System Settings, setup explains how to remove stale entries, since an entry left by an older build can block the new one.

**Motion and rendering.** The deck is a stack of transparent layers rendered in Blender and animated live, so it looks like an object rather than a drawing. Tape is drawn thicker than real tape, so the packs visibly change within a few seconds of speech. Rotating parts are lit only from overhead and the oxide pack is coloured by radius alone, so turning them never changes their shading. The hubs' blur stands for a 1/15 s exposure. Signal bands are scaled against the peak measured on a reference recording, because a live signal's maximum isn't known in advance. The deck's motion state changes only when a new audio frame arrives, and every frame already republishes the pill's state, so the motion is not published separately: that would send a second, redundant change notification per frame.

**Visual language.** The materials (paper, ink, shell, oxide, label yellow) never signal state; the signal colours (REC red, READ blue, magenta for a problem) light only the head and the lamp. Labels and states are set in tracked caps like a label maker, every number in a monospaced face, and values the user reads in plain SF Pro. The menu bar cassette is drawn on the system's own 18 pt grid and 1.7 pt line, so it sits beside the other menu bar icons as an equal.

**Privacy.** Vocal keeps a dictation history on this Mac: the text, when it was said and which app it was for, one file per dictation in `~/Library/Application Support/Vocal/History/`, excluded from backups. It is kept for 1 hour, 24 hours or 7 days, 24 hours by default, and can be turned off, which deletes the history files at once and writes nothing more to disk. With history off, the most recent dictation that was copied rather than typed is still held in memory and listed in Settings and All history until the next dictation lands, it is deleted, or Vocal quits. Nothing is added to history if secure input is on when a take is stopped or retried.

**Out of scope.** No cloud transcription, auto-stop on silence, push-to-talk, AI rewriting, or languages other than English. Vocal is built from source; a notarised download, auto-update and a Homebrew cask can be added later without restructuring.

## Android

Vocal for Android is the same idea on a phone: a small bubble floats over whatever you are writing in; tap it, speak, tap again, and the words are typed into the focused field. The speech model runs on the phone. It is built for one person's Samsung Galaxy Z Flip 6, and it lives in `android/`.

**The bubble.** The bubble is the Reel icon alive, its layers rendered from `tools/icon-render`. Hub and pack turn at `level × 42 pt/s`, with each reel's angular speed taken from its pack radius, as on the Mac deck. The lamp's glow is the level, and a soft halo under it keeps the middle levels from reading as mud. While a take is being read, a blue arc moves round the reel; it is indeterminate, because the model reports no progress. A problem lights the lamp magenta, `#DD1C7D`, which is `#D81B7A` lightened until the lamp reaches 3:1 against its shell bezel. Under Reduce Motion the reel holds still and the ring pulses.

**Presence.** The reel shows only while a keyboard is open, a take is busy, or an outcome label is still within its window. With no keyboard and nothing to say, nothing of Vocal is on screen. It is hidden while the focused field is a password field.

- Plain labels fade after 2.4 s. Labels that end in "tap to …" stay while the keyboard is open, and last 10 s with it closed. If the keyboard closes mid-take, the reel stays until the outcome label's window ends.
- Its position is remembered per screen shape, so folding or unfolding the phone gives each shape its own spot.
- A long-press on the reel, or a tap on `Didn't type — tap to get it back`, opens the recent list over the keyboard: up to five dictations, newest first, each with `Insert` and `Copy`, and `All history` at the foot. Insert types into the focused field; Copy is the only way the list touches the clipboard, and it marks the clip as sensitive. The list takes no keyboard focus, so the field keeps its focus. A touch outside the list closes it, and so does the keyboard closing.

**Typing.** The target is captured when you stop, and the text is typed only if that field still has focus. Vocal types through the accessibility service's own input connection with `commitText` and reads the field back. It falls through to merging the text in at the selection with `SET_TEXT` only when it is certain nothing changed, so a read-back it cannot trust never types the words twice. If neither lands, the label says `Didn't type — tap to get it back`. A dictation never touches the clipboard. The text is inserted as it is, with no space added, as on the Mac.

**History.** Every dictation that produced text is saved with its time and the app it was meant for, except one typed into a password field. Entries live only in the app's private storage, one file each, written to a temporary file and renamed so a crash cannot leave half an entry. The person chooses to keep them for Off, 1 hour, 24 hours or 7 days, with 24 hours the default; shortening the choice deletes what is now too old at once, and Off deletes everything. A timer deletes entries as they expire. A dictation that didn't type is held in memory until the next one, even with history Off. Settings → History lists what is kept, newest first, with Copy and Delete for each and Delete all; Copy is the only way a dictation reaches the clipboard. There is no Insert there, because the History screen is in front and no field is waiting.

**Takes.** A take streams to a WAV file as it is recorded. It is read in pieces of at most 30 s, each cut at the quietest 200 ms in the last 10 s of its window. While you are still recording, finished pieces are read ahead in a fixed window, so a five-minute take costs no more memory than a short one and little is left to read when you stop. A failed read is retried once. The latest failed take is kept for one manual retry; if that fails too, it is dropped and the label says so once, so a tap can always record again. If the microphone is held by another app or a call, the label says `Mic is busy — tap to try again`, and a tap starts a new recording.

**Recording over other apps.** Android only lets an app record while another is in front if it runs a microphone foreground service. Vocal starts one on the tap. Where Android refuses that, it falls back to a silent always-on `Vocal is ready` service, which keeps the right to record.

**Microphones.** The phone's own microphone is the default. An external microphone is chosen by its type and address. If it goes away, recording carries on with the phone mic, and the label says `Using phone mic` or `Switched to phone mic`.

**The model.** It is Parakeet TDT 0.6B v2, int8, run by sherpa-onnx on the CPU with 6 threads, the fastest setting measured on the Flip 6. The files and their hashes are pinned to a fixed commit on Hugging Face, and the download resumes where it stopped. It uses Wi-Fi only, unless the person allows mobile data once; a Wi-Fi network behind a captive portal waits. The model is kept in memory after the first read and released when Android asks to trim background memory; the next take loads it again.

**Setup.** Setup is one screen with three steps and shows one action at a time, with a download line under it. Opening Vocal again once everything is done goes to Settings, which shows the state of each step and pins the next action if one is undone.

## Concurrency

`MicRecorder` is marked `@unchecked Sendable` because it is safe by confinement, which the compiler cannot check. Every piece of its mutable state is read and written only on its private serial queue, and that includes its two collaborators: `EngineInputTap`, which owns the audio engine, the tap and whether the input unit has been pinned to a device, and `TakeWriter`, which owns the open file, the converter and the signal analyser. Neither collaborator is `Sendable` or has a lock of its own; they are safe only because `MicRecorder` calls them from that queue and from nowhere else. The public methods hop onto the queue before touching anything, the engine's tap copies each buffer out of the engine and the recorder's receiver hands the copy to the queue, and configuration-change notifications are forwarded to the queue too. A new property on any of the three types must follow the same rule: reach it only from the queue, or the type stops being safe and nothing will say so.

`PasteboardInserter` is `@unchecked Sendable` because `NSPasteboard` is not marked `Sendable` but is documented as safe to use from any thread; its other stored property, the key-event poster, is itself `Sendable`.

`TakeWriter` converts every take to 16 kHz mono with the converter's downmix switched on. Without it, a mono output keeps only the first input channel, and some audio interfaces carry the voice on channel 2 or later, so those takes would be recorded silent.
