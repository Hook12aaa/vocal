import AVFoundation
import Foundation
import os
import VocalAudio
import VocalCore

let url = FileManager.default.temporaryDirectory.appendingPathComponent("vocal-rec-check-\(UUID().uuidString).caf")
let recorder = MicRecorder(input: .systemDefault)
try await Task.sleep(for: .seconds(1))

let clock = ContinuousClock()
let requested = clock.now
let firstFrame = OSAllocatedUnfairLock<ContinuousClock.Instant?>(initialState: nil)
try await recorder.start(
    writingTo: url,
    onFrame: { _ in firstFrame.withLock { if $0 == nil { $0 = clock.now } } },
    onInterruption: { print("interrupted: \($0)") })
let started = clock.now - requested

try await Task.sleep(for: .seconds(3))
try await recorder.stop()

let file = try AVAudioFile(forReading: url)
let firstFrameAfter = firstFrame.withLock { $0 }.map { $0 - requested }
print("start latency: \(started.formatted(.units(allowed: [.milliseconds])))")
print("first frame after: \(firstFrameAfter.map { $0.formatted(.units(allowed: [.milliseconds])) } ?? "none")")
print("file: \(url.path)")
print("duration: \(Double(file.length) / file.fileFormat.sampleRate) s at \(file.fileFormat.sampleRate) Hz, \(file.fileFormat.channelCount) ch")
