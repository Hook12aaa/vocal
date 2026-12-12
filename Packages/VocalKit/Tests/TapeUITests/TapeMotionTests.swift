import Testing
import Foundation
import VocalCore
import TestFixtures
@testable import TapeUI

private func motion(afterFrames count: Int, of features: FixtureFeatures) -> TapeMotion {
    var m = TapeMotion()
    let dt = 1.0 / Double(features.fps)
    for i in 0..<count {
        m.advance(SignalFrame(level: features.level[i], bands: features.bands[i]), dt: dt)
    }
    return m
}

private func spikePrintCells(_ features: FixtureFeatures, frames count: Int) -> [PrintCell] {
    let dt = 1.0 / Double(features.fps)
    var travel: [Double] = [], step: [Double] = []
    var x = 0.0
    for i in 0..<count {
        let dx = features.level[i] * 42.0 * dt
        x += dx
        travel.append(x)
        step.append(dx)
    }
    var tracks: [[Double]] = []
    for i in 0..<count {
        var groups: [Double] = []
        for k in 0..<4 {
            let group: ArraySlice<Double> = features.bands[i][k * 6 ..< k * 6 + 6]
            groups.append(group.reduce(0, +) / 6)
        }
        tracks.append(groups)
    }
    let n = max(1, Int((travel[count - 1] / 2.0).rounded(.up)))
    var acc = Array(repeating: [0.0, 0.0, 0.0, 0.0], count: n)
    var w = Array(repeating: 0.0, count: n)
    var lv = Array(repeating: 0.0, count: n)
    for j in 0..<count where step[j] > 0 {
        let k = min(n - 1, Int((travel[j] - step[j] / 2) / 2.0))
        for t in 0..<4 { acc[k][t] += tracks[j][t] * step[j] }
        w[k] += step[j]
        lv[k] += features.level[j] * step[j]
    }
    var cells: [PrintCell] = []
    for k in 0..<n where w[k] > 0 {
        let weight: Double = w[k]
        cells.append(PrintCell(start: Double(k) * 2.0, level: lv[k] / weight, tracks: acc[k].map { $0 / weight }))
    }
    return cells
}

@Suite struct TapeMotionTests {
    @Test func packsAtReferenceFrames() throws {
        let features = try Fixture.features()
        let expected: [Int: (take: Double, supply: Double)] = [66: (4.8, 11.2), 169: (6.5, 10.3), 420: (9.0, 8.2)]
        for (index, radii) in expected {
            let m = motion(afterFrames: index + 1, of: features)
            #expect(abs(m.takeRadius - radii.take) < 0.05, "frame \(index) take-up \(m.takeRadius)")
            #expect(abs(m.supplyRadius - radii.supply) < 0.05, "frame \(index) supply \(m.supplyRadius)")
        }
    }

    @Test func silenceDoesNotMoveTape() throws {
        let features = try Fixture.features()
        var m = motion(afterFrames: 100, of: features)
        let before = m
        m.advance(.flat(0), dt: 1.0 / 60)
        #expect(m.travel == before.travel)
        #expect(m.sideTravel == before.sideTravel)
        #expect(m.takeAngle == before.takeAngle && m.supplyAngle == before.supplyAngle)
        #expect(m.takeRadius == before.takeRadius && m.supplyRadius == before.supplyRadius)
        #expect(m.printCells == before.printCells)
        #expect(m.takeSpin == 0 && m.supplySpin == 0)
    }

    @Test func radiiConserveArea() throws {
        let features = try Fixture.features()
        var m = TapeMotion()
        for i in 0..<features.level.count {
            m.advance(SignalFrame(level: features.level[i], bands: features.bands[i]), dt: 1.0 / 60)
            let area = Double.pi * (m.takeRadius * m.takeRadius - 16) + Double.pi * (11.5 * 11.5 - m.supplyRadius * m.supplyRadius)
            #expect(abs(area - 2 * TapeMotion.thickness * m.sideTravel) < 1e-9)
        }
    }

    @Test func sideHoldsAboutSevenSecondsOfLoudSpeech() {
        #expect(abs(TapeMotion.sideCapacity - Double.pi * (11.5 * 11.5 - 4 * 4) / 1.2) < 1e-12)
        #expect((7...7.5).contains(TapeMotion.sideCapacity / TapeMotion.speed))
    }

    @Test func autoReversesWhenASideFills() {
        var m = TapeMotion()
        var reverseSeen = false
        for _ in 0..<(12 * 60) {
            let sideBefore = m.side
            m.advance(.flat(1.0), dt: 1.0 / 60)
            if m.side != sideBefore {
                reverseSeen = true
                #expect(m.isReversing)
                #expect(m.sideTravel == 0)
                #expect(m.takeRadius == TapeMotion.hubRadius && m.supplyRadius == TapeMotion.fullRadius)
            }
        }
        #expect(reverseSeen)
        #expect(m.side == .b)
        #expect(m.travel > TapeMotion.sideCapacity)
    }

    @Test func reverseLastsThreeHundredFiftyMilliseconds() {
        var m = TapeMotion()
        while m.side == .a { m.advance(.flat(1.0), dt: 1.0 / 60) }
        #expect(m.isReversing)
        for _ in 0..<20 { m.advance(.flat(0), dt: 1.0 / 60) }
        #expect(m.isReversing)
        for _ in 0..<2 { m.advance(.flat(0), dt: 1.0 / 60) }
        #expect(!m.isReversing)
    }

    @Test func printCellsAreCausal() throws {
        let features = try Fixture.features()
        let incremental = motion(afterFrames: features.level.count, of: features)
        for count in [1, 66, 170, 421, features.level.count] {
            let prefix = motion(afterFrames: count, of: features)
            let reference = spikePrintCells(features, frames: count)
            #expect(prefix.printCells.count == reference.count)
            for (a, b) in zip(prefix.printCells, reference) {
                #expect(a.start == b.start)
                #expect(abs(a.level - b.level) < 1e-12)
                for (x, y) in zip(a.tracks, b.tracks) { #expect(abs(x - y) < 1e-12) }
            }
        }
        #expect(incremental.printCells == motion(afterFrames: features.level.count, of: features).printCells)
    }
}
